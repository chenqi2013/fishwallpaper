import SpriteKit
import Combine
import ImageIO

private struct WatchFishArt: Decodable {
    struct Profile: Decodable { let id: Int; let texture: String; let finColor: String; let widths: [Double] }
    let profiles: [Profile]
}

private final class SwimmingFishNode: SKNode {
    private static let sourceGrid: [SIMD2<Float>] = (0..<34).map { SIMD2(Float($0 % 17) / 16, Float($0 / 17)) }
    let body: SKSpriteNode
    let shadow: SKSpriteNode
    let fins: [SKSpriteNode]
    let widths: [Double]
    init(texture: SKTexture, fin: SKTexture, profile: WatchFishArt.Profile) {
        body = SKSpriteNode(texture: texture); shadow = SKSpriteNode(texture: texture)
        fins = (0..<4).map { _ in SKSpriteNode(texture: fin) }; widths = profile.widths
        super.init()
        for node in [body, shadow] { node.anchorPoint = CGPoint(x: 0.625, y: 0.5) }
        shadow.color = .black; shadow.colorBlendFactor = 1; shadow.alpha = 0.14; shadow.zPosition = -2
        addChild(shadow)
        let hex = UInt32(profile.finColor.dropFirst(), radix: 16) ?? 0xf3f0e6
        for node in fins {
            node.anchorPoint = CGPoint(x: 1.0 / 21, y: 0.5)
            node.color = SKColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
            node.colorBlendFactor = 1; node.alpha = 0.85; node.zPosition = -1; addChild(node)
        }
        addChild(body)
    }
    required init?(coder: NSCoder) { fatalError("Programmatic fish node") }
    func apply(_ f: Koi, pond: WatchPond, reduceMotion: Bool) {
        let scale = pond.scale(for: f), center = SIMD2(f.x * pond.width, f.y * pond.height)
        position = CGPoint(x: center.x, y: pond.height - center.y); zRotation = -f.angle; zPosition = 20 + (1 - f.depth)
        setScale(1 - f.depth * 0.09)
        let vertices = WatchFishGeometry.grid(f, scale: scale, center: center, reduceMotion: reduceMotion)
        let grid = SKWarpGeometryGrid(columns: 16, rows: 1, sourcePositions: Self.sourceGrid, destinationPositions: vertices)
        for node in [body, shadow] { node.size = CGSize(width: 96 * scale, height: 28 * scale); node.warpGeometry = grid }
        body.alpha = 0.96 - f.depth * 0.08
        let offset = 3 + (1 - f.depth) * 3, c = cos(f.angle), s = sin(f.angle)
        shadow.position = CGPoint(x: offset * c + offset * s, y: offset * s - offset * c)
        let points = WatchFishGeometry.pose(f, scale: scale, reduceMotion: reduceMotion)
        let flow = f.v / (92 * scale)
        let base = 1.05 - 0.6 * min(1, flow / 1.4) + (f.thrust < 0.3 ? sin(pond.time * 4.2 + Double(f.style)) * 0.16 : 0)
        for (j, index) in [4, 8].enumerated() {
            let n = WatchFishGeometry.normal(points, index), heading = atan2(-n.x, n.y)
            for (k, side) in [1.0, -1.0].enumerated() {
                let node = fins[j * 2 + k], size = j == 0 ? 1.0 : 0.58
                let spread = (base + WatchFishGeometry.clamp(side * f.turn * 0.35, -0.3, 0.5)) * (j == 0 ? 0.95 : 0.55)
                let p = points[index] + n * (widths[index] * scale * 0.8 * side) - center
                node.position = CGPoint(x: p.x * c + p.y * s, y: p.x * s - p.y * c)
                node.zRotation = -(heading + side * (.pi - spread) - f.angle)
                node.size = CGSize(width: 21 * scale * 0.85 * size, height: 14 * scale * 0.85 * size)
                node.yScale = side
            }
        }
    }
}

/// SpriteKit renders the app's textures on one continuous 16-section deforming mesh per fish.
final class WatchPondScene: SKScene, ObservableObject {
    let pond = WatchPond()
    var reduceMotion = false
    private var settings = PondInteractionSettings()
    private let bed = SKSpriteNode()
    private let shade = SKSpriteNode(color: SKColor(red: 0.02, green: 0.08, blue: 0.2, alpha: 1), size: .zero)
    private let ring = SKShapeNode()
    private var fishNodes: [SwimmingFishNode] = []
    private var pellets: [UUID: SKSpriteNode] = [:]
    private var backgroundID = ""
    private(set) var assetsReady = false
    private(set) var renderedFrames = 0
    private var firstFrame = 0.0, lastFrame = 0.0
    var measuredFPS: Double { lastFrame > firstFrame ? Double(max(0, renderedFrames - 1)) / (lastFrame - firstFrame) : 0 }

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill; backgroundColor = SKColor(red: 0.06, green: 0.125, blue: 0.2, alpha: 1)
        bed.zPosition = -100; addChild(bed); shade.zPosition = 1000; addChild(shade)
        ring.strokeColor = .white; ring.lineWidth = 0.7; ring.fillColor = .clear; ring.zPosition = 501; addChild(ring)
        loadFishArt(); configure(PondSettingsSync.shared.settings); layoutScene(); synchronizeNodes()
    }
    required init?(coder: NSCoder) { fatalError("Programmatic pond scene") }
    private func texture(_ name: String) -> SKTexture? {
        guard let url = Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "watch-fish"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let result = SKTexture(cgImage: image); result.filteringMode = .linear; return result
    }
    private func loadFishArt() {
        guard let url = Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: "watch-fish"),
              let data = try? Data(contentsOf: url), let art = try? JSONDecoder().decode(WatchFishArt.self, from: data),
              art.profiles.count == 8, let fin = texture("fin.png") else { NSLog("Missing Watch fish art"); return }
        for profile in art.profiles.sorted(by: { $0.id < $1.id }) {
            guard profile.widths.count == 17, let body = texture(profile.texture) else { return }
            let node = SwimmingFishNode(texture: body, fin: fin, profile: profile); fishNodes.append(node); addChild(node)
        }
        assetsReady = fishNodes.count == 8
    }
    func configure(_ next: PondInteractionSettings) {
        settings = next
        if backgroundID != next.background {
            backgroundID = next.background
            bed.texture = SKTexture(imageNamed: next.background == "lotus" ? "PondBackground" : "Backdrop-\(next.background)")
            layoutScene()
        }
        shade.alpha = next.night ? 0.48 : 0
    }
    override func didChangeSize(_ oldSize: CGSize) { layoutScene(); synchronizeNodes() }
    private func layoutScene() {
        pond.setViewport(size)
        if let dimensions = bed.texture?.size(), dimensions.width > 0, dimensions.height > 0 {
            let scale = max(size.width / dimensions.width, size.height / dimensions.height)
            bed.size = CGSize(width: dimensions.width * scale, height: dimensions.height * scale)
        }
        bed.position = CGPoint(x: size.width / 2, y: size.height / 2)
        shade.size = size; shade.position = bed.position
    }
    @discardableResult func tap(at point: CGPoint) -> Bool {
        let fed = pond.tap(at: point, feedOn: settings.feedOn); synchronizeNodes(); return fed
    }
    override func update(_ currentTime: TimeInterval) {
        if renderedFrames == 0 { firstFrame = currentTime }
        lastFrame = currentTime; renderedFrames += 1
        pond.step(Date(timeIntervalSinceReferenceDate: currentTime), speed: settings.speed, reduceMotion: reduceMotion)
        synchronizeNodes()
    }
    func synchronizeNodes() {
        for (i, node) in fishNodes.enumerated() { node.apply(pond.fish[i], pond: pond, reduceMotion: reduceMotion) }
        let visible = Set(pond.food.map(\.id))
        for id in Array(pellets.keys) where !visible.contains(id) { pellets.removeValue(forKey: id)?.removeFromParent() }
        for food in pond.food {
            let node: SKSpriteNode
            if let previous = pellets[food.id] { node = previous }
            else {
                node = SKSpriteNode(color: SKColor(red: 0.87, green: 0.62, blue: 0.25, alpha: 1), size: CGSize(width: 2, height: 2))
                node.zPosition = 500; pellets[food.id] = node; addChild(node)
            }
            node.position = CGPoint(x: Double(food.point.x) * pond.width, y: (1 - Double(food.point.y)) * pond.height)
            node.alpha = min(1, max(0, (16 - food.age) / 2))
        }
        if let p = pond.ripple, pond.rippleAge < 1.8 {
            let radius = 4 + pond.rippleAge * 28
            ring.path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
            ring.position = CGPoint(x: Double(p.x) * pond.width, y: (1 - Double(p.y)) * pond.height)
            ring.alpha = (1 - pond.rippleAge / 1.8) * 0.6; ring.isHidden = false
        } else { ring.isHidden = true }
    }
}

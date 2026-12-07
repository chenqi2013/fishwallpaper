import SpriteKit
import Combine
import ImageIO

private struct WatchFishArt: Decodable {
    struct Profile: Decodable { let id: Int; let texture: String; let finColor: String; let widths: [Double] }
    let profiles: [Profile]
    let species: [WatchSpecies]
    struct Water: Decodable { let tint: [Double]; let caustic: Double; let fullTank: Bool? }
    let water: [String: Water]
}

private final class SwimmingFishNode: SKNode {
    private static let sourceGrid: [SIMD2<Float>] = (0..<34).map { SIMD2(Float($0 % 17) / 16, Float($0 / 17)) }
    let body: SKSpriteNode
    let shadow: SKSpriteNode
    let fins: [SKSpriteNode]
    let widths: [Double]
    let naturalFinColor: String
    private var appliedColor: String?
    init(texture: SKTexture, fin: SKTexture, profile: WatchFishArt.Profile) {
        naturalFinColor = profile.finColor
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
    func apply(_ f: Koi, pond: WatchPond, reduceMotion: Bool, refraction: SIMD2<Double> = .zero) {
        if appliedColor != f.color {
            appliedColor = f.color
            let rgb = WatchFishColor.rgb(f.color ?? "#ffffff")
            body.color = SKColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1)
            body.colorBlendFactor = f.color == nil ? 0 : 0.65
            let fin = WatchFishColor.rgb(f.color ?? naturalFinColor)
            for node in fins { node.color = SKColor(red: fin.0, green: fin.1, blue: fin.2, alpha: 1) }
        }
        let scale = pond.scale(for: f), center = SIMD2(f.x * pond.width, f.y * pond.height)
        position = CGPoint(x: center.x + refraction.x, y: pond.height - center.y - refraction.y); zRotation = -f.angle; zPosition = 20 + (1 - f.depth)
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
    private let waterShader = WatchWaterShader()
    private var surface: WatchSurfaceLayer?
    private var waterPresets: [String: WatchFishArt.Water] = [:]
    private var pelletTexture: SKTexture?
    private var fishNodes: [Int: SwimmingFishNode] = [:]
    private var koiProfiles: [WatchFishArt.Profile] = []
    private var finTexture: SKTexture?
    private var textures: [String: SKTexture] = [:]
    private(set) var speciesCatalog: [WatchSpecies] = []
    private let schoolStore = WatchSchoolStore()
    private let resources: Bundle
    private var pellets: [UUID: SKSpriteNode] = [:]
    private var pelletShadows: [UUID: SKSpriteNode] = [:]
    private var backgroundID = ""
    private(set) var assetsReady = false
    private(set) var renderedFrames = 0
    private var firstFrame = 0.0, lastFrame = 0.0
    var measuredFPS: Double { lastFrame > firstFrame ? Double(max(0, renderedFrames - 1)) / (lastFrame - firstFrame) : 0 }
    var effectNodeCount: Int { surface?.activeNodeCount ?? 0 }
    var activeWaves: Int { surface?.effects.pulses.count ?? 0 }

    override convenience init(size: CGSize) { self.init(size: size, resources: .main) }
    init(size: CGSize, resources: Bundle) {
        self.resources = resources
        super.init(size: size)
        scaleMode = .resizeFill; backgroundColor = SKColor(red: 0.06, green: 0.125, blue: 0.2, alpha: 1)
        bed.zPosition = -100; addChild(bed); shade.zPosition = 1000; addChild(shade)
        bed.shader = waterShader.shader
        loadFishArt()
        #if os(watchOS)
        configure(PondSettingsSync.shared.settings)
        #else
        configure(PondInteractionSettings())
        #endif
        layoutScene(); synchronizeNodes()
    }
    required init?(coder: NSCoder) { fatalError("Programmatic pond scene") }
    private func texture(_ name: String) -> SKTexture? {
        guard let url = resources.url(forResource: name, withExtension: nil, subdirectory: "watch-fish"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let result = SKTexture(cgImage: image); result.filteringMode = .linear; return result
    }
    private func loadFishArt() {
        guard let url = resources.url(forResource: "manifest", withExtension: "json", subdirectory: "watch-fish"),
              let data = try? Data(contentsOf: url), let art = try? JSONDecoder().decode(WatchFishArt.self, from: data),
              art.profiles.count == 8, let fin = texture("fin.png") else { NSLog("Missing Watch fish art"); return }
        guard let pellet = texture("pellet.png"), let glow = texture("glow.png"), let ring = texture("ring.png") else { return }
        pelletTexture = pellet; waterPresets = art.water
        let layer = WatchSurfaceLayer(glow: glow, bubble: ring, crumb: pellet); surface = layer; addChild(layer)
        koiProfiles = art.profiles.sorted { $0.id < $1.id }
        speciesCatalog = art.species
        finTexture = fin
        guard speciesCatalog.count == 41, speciesCatalog.allSatisfy({ $0.widths.count == 17 }) else { return }
        #if !LIVINGFISH_SCREENSAVER
        if let records = schoolStore.load(catalog: speciesCatalog) { try? pond.restoreSchool(records, catalog: speciesCatalog) }
        #endif
        assetsReady = true
    }
    func saveSchool(_ plans: [WatchFishPlan]) throws {
        let original = pond.fish
        do {
            try pond.applySchool(plans, catalog: speciesCatalog)
            try schoolStore.save(pond.fish, catalog: speciesCatalog)
        } catch { pond.fish = original; throw error }
        pond.resetClock(); synchronizeNodes()
    }
    /// Imported schools can reuse serial IDs for different species; discard their old art nodes.
    func resetFishNodes() {
        for node in fishNodes.values { node.removeFromParent() }
        fishNodes.removeAll()
    }
    func configure(_ next: PondInteractionSettings) {
        settings = next
        if backgroundID != next.background {
            backgroundID = next.background
            #if os(macOS)
            let path = next.background == "lotus" ? "assets/pond.jpg" : "assets/backgrounds/\(next.background).jpg"
            if let root = resources.resourceURL, let image = NSImage(contentsOf: root.appendingPathComponent(path)) {
                bed.texture = SKTexture(image: image)
            }
            #else
            bed.texture = SKTexture(imageNamed: next.background == "lotus" ? "PondBackground" : "Backdrop-\(next.background)")
            #endif
            layoutScene()
        }
        shade.alpha = next.night ? 0.48 : 0
    }
    override func didChangeSize(_ oldSize: CGSize) { layoutScene(); synchronizeNodes() }
    private func layoutScene() {
        pond.setViewport(size)
        if let dimensions = bed.texture?.size(), dimensions.width > 0, dimensions.height > 0 {
            let scale = max(size.width / dimensions.width, size.height / dimensions.height)
            bed.size = waterPresets[backgroundID]?.fullTank == true ? size : CGSize(width: dimensions.width * scale, height: dimensions.height * scale)
        }
        bed.position = CGPoint(x: size.width / 2, y: size.height / 2)
        shade.size = size; shade.position = bed.position
    }
    @discardableResult func tap(at point: CGPoint) -> Bool {
        let fed = pond.tap(at: point, feedOn: settings.feedOn); synchronizeNodes(); return fed
    }
    override func update(_ currentTime: TimeInterval) {
        let delta = renderedFrames == 0 ? 0 : min(0.05, max(0, currentTime - lastFrame))
        if renderedFrames == 0 { firstFrame = currentTime }
        lastFrame = currentTime; renderedFrames += 1
        pond.step(Date(timeIntervalSinceReferenceDate: currentTime), speed: settings.speed, reduceMotion: reduceMotion)
        surface?.effects.advance(delta)
        synchronizeNodes()
    }
    func synchronizeNodes() {
        surface?.effects.ingest(pond.drainWaterEvents(), reduceMotion: reduceMotion)
        let identities = Set(pond.fish.map(\.style))
        for key in Array(fishNodes.keys) where !identities.contains(key) { fishNodes.removeValue(forKey: key)?.removeFromParent() }
        for f in pond.fish {
            let node: SwimmingFishNode
            if let existing = fishNodes[f.style] { node = existing }
            else {
                guard let fin = finTexture, let info = speciesCatalog.first(where: { $0.id == f.species }) else { continue }
                let profile = f.species == "koi" ? koiProfiles[f.style % koiProfiles.count] : WatchFishArt.Profile(id: f.style, texture: info.texture, finColor: info.finColor, widths: info.widths)
                let body: SKTexture
                if let cached = textures[profile.texture] { body = cached }
                else { guard let loaded = texture(profile.texture) else { continue }; body = loaded; textures[profile.texture] = loaded }
                node = SwimmingFishNode(texture: body, fin: fin, profile: profile); fishNodes[f.style] = node; addChild(node)
            }
            let point = CGPoint(x: f.x, y: f.y)
            let offset = reduceMotion ? SIMD2<Double>.zero : surface?.effects.displacement(at: point, size: size) ?? .zero
            node.apply(f, pond: pond, reduceMotion: reduceMotion, refraction: offset)
        }
        let visible = Set(pond.food.map(\.id))
        for id in Array(pellets.keys) where !visible.contains(id) {
            pellets.removeValue(forKey: id)?.removeFromParent(); pelletShadows.removeValue(forKey: id)?.removeFromParent()
        }
        for food in pond.food {
            let node: SKSpriteNode
            if let previous = pellets[food.id] { node = previous }
            else {
                node = SKSpriteNode(texture: pelletTexture)
                node.zPosition = 500; pellets[food.id] = node; addChild(node)
                let shadow = SKSpriteNode(texture: pelletTexture); shadow.color = .black; shadow.colorBlendFactor = 1; shadow.alpha = 0.17; shadow.zPosition = 490
                pelletShadows[food.id] = shadow; addChild(shadow)
            }
            let origin = food.origin ?? food.point, flight = reduceMotion ? 1 : min(1, food.age / food.landingTime)
            let arc = sin(flight * .pi) * 7
            let x = origin.x + (food.point.x - origin.x) * flight, y = origin.y + (food.point.y - origin.y) * flight
            let bob = food.landed ? sin(pond.time * 2.2 + food.drift) * 0.3 : 0
            node.position = CGPoint(x: Double(x) * pond.width, y: (1 - Double(y)) * pond.height + arc + bob)
            node.size = CGSize(width: 4.2 * (1 + (1 - flight) * 0.35), height: 4.2 * (1 + (1 - flight) * 0.35))
            node.zRotation = food.drift + pond.time * 0.08; node.alpha = min(1, max(0, (16 - food.age) / 2))
            if let shadow = pelletShadows[food.id] {
                shadow.position = CGPoint(x: Double(x) * pond.width + 1.5, y: (1 - Double(y)) * pond.height - 1.5)
                shadow.size = CGSize(width: 4, height: 4); shadow.alpha = 0.16 * node.alpha
            }
        }
        surface?.render(size: size, night: settings.night)
        waterShader.update(size: size, bed: bed.size, time: pond.time, caustic: waterPresets[settings.background]?.caustic ?? 0.4,
                           night: settings.night, reduced: reduceMotion, pulses: surface?.effects.shaderPulses ?? [])
    }
}

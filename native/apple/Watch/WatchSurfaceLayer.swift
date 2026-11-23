import SpriteKit

/// Reuses native nodes and App textures for ripples, splash droplets, bubbles and swallowed crumbs.
final class WatchSurfaceLayer: SKNode {
    let effects = WatchSurfaceEffects()
    private var rings: [Int: SKShapeNode] = [:]
    private var particles: [Int: SKSpriteNode] = [:]
    private let glow: SKTexture
    private let bubble: SKTexture
    private let crumb: SKTexture
    var activeNodeCount: Int { rings.count + particles.count }
    init(glow: SKTexture, bubble: SKTexture, crumb: SKTexture) {
        self.glow = glow; self.bubble = bubble; self.crumb = crumb
        super.init(); zPosition = 501
    }
    required init?(coder: NSCoder) { fatalError("Programmatic water effects") }
    func render(size: CGSize, night: Bool) {
        let aliveRings = Set(effects.pulses.map(\.id)), aliveParticles = Set(effects.particles.map(\.id))
        for id in Array(rings.keys) where !aliveRings.contains(id) { rings.removeValue(forKey: id)?.removeFromParent() }
        for id in Array(particles.keys) where !aliveParticles.contains(id) { particles.removeValue(forKey: id)?.removeFromParent() }
        for wave in effects.pulses {
            let node: SKShapeNode
            if let old = rings[wave.id] { node = old }
            else {
                node = SKShapeNode(); node.strokeColor = SKColor(white: 0.96, alpha: 1); node.fillColor = .clear; node.lineWidth = 0.6
                let shadow = SKShapeNode(); shadow.name = "rim-shadow"; shadow.strokeColor = SKColor(white: 0.04, alpha: 1)
                shadow.fillColor = .clear; shadow.lineWidth = 0.65; shadow.position.y = -0.45; shadow.alpha = 0.45; shadow.zPosition = -1
                node.addChild(shadow); rings[wave.id] = node; addChild(node)
            }
            node.isHidden = wave.age < 0
            let r = wave.radius
            if wave.kind == .wake {
                let path = CGMutablePath()
                for side in [-1.0, 1.0] {
                    path.move(to: CGPoint(x: 1, y: side * r * 0.18))
                    path.addQuadCurve(to: CGPoint(x: -r, y: side * r * 0.65), control: CGPoint(x: -r * 0.35, y: side * r * 0.55))
                }
                node.path = path; node.zRotation = -wave.direction; node.lineWidth = 0.45
                node.alpha = wave.opacity * 0.9
            } else {
                node.path = CGPath(ellipseIn: CGRect(x: -r, y: -r * 0.94, width: r * 2, height: r * 1.88), transform: nil)
                node.zRotation = 0
                node.alpha = wave.opacity * (wave.kind == .gulp ? 0.34 : 0.22) * (night ? 0.7 : 1)
            }
            (node.childNode(withName: "rim-shadow") as? SKShapeNode)?.path = node.path
            node.position = CGPoint(x: wave.point.x * size.width, y: (1 - wave.point.y) * size.height)
        }
        for p in effects.particles {
            let node: SKSpriteNode
            if let old = particles[p.id] { node = old }
            else {
                node = SKSpriteNode(texture: p.kind == .crumb ? crumb : p.kind == .bubble ? bubble : glow)
                particles[p.id] = node; addChild(node)
            }
            let offset = p.offset(), scale = p.kind == .bubble ? 1 + p.age * 0.9 : 1 - p.age / p.life * 0.6
            node.position = CGPoint(x: p.point.x * size.width + offset.x, y: (1 - p.point.y) * size.height - offset.y)
            node.size = CGSize(width: p.size * 2.8 * scale, height: p.size * 2.8 * scale)
            node.alpha = p.opacity * (p.kind == .crumb ? 0.9 : 0.65)
        }
    }
}

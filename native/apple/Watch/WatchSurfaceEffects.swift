import Foundation

enum WatchWaterEventKind { case touch, feed, landing, gulp, wake }
struct WatchWaterEvent {
    let kind: WatchWaterEventKind
    let point: CGPoint
    var strength = 1.0
    var direction = 0.0
}
struct WatchWaterPulse: Identifiable {
    let id: Int
    let kind: WatchWaterEventKind
    let point: CGPoint
    let strength: Double
    let direction: Double
    let life: Double
    let speed: Double
    var age: Double
    var radius: Double { 3 + max(0, age) * speed }
    var opacity: Double { age < 0 ? 0 : pow(max(0, 1 - age / life), 1.7) * strength }
}
struct WatchWaterParticle: Identifiable {
    enum Kind { case spray, bubble, crumb }
    let id: Int
    let kind: Kind
    let point: CGPoint
    let velocity: SIMD2<Double>
    let height: Double
    let size: Double
    let life: Double
    var age = 0.0
    func offset() -> SIMD2<Double> {
        let t = max(0, age), arc = sin(min(1, t / life) * .pi) * height
        return velocity * ((1 - exp(-t * 3)) / 3) + SIMD2(0, -arc)
    }
    var opacity: Double { pow(max(0, 1 - age / life), 1.2) }
}

/// Bounded transient effects, aged in real animation time rather than swimming speed.
final class WatchSurfaceEffects {
    private(set) var pulses: [WatchWaterPulse] = []
    private(set) var particles: [WatchWaterParticle] = []
    private var serial = 0
    private var seed: UInt64 = 937
    private var random: Double { seed = (seed &* 1664525 &+ 1013904223) & 0xffffffff; return Double(seed) / 4294967296 }
    func ingest(_ events: [WatchWaterEvent], reduceMotion: Bool) {
        for e in events {
            if e.kind == .wake && reduceMotion { continue }
            let rings = (e.kind == .touch || e.kind == .feed) && !reduceMotion ? 3 : 1
            for i in 0..<rings {
                serial += 1
                let life = e.kind == .wake ? 1.0 : e.kind == .landing ? 0.85 : e.kind == .gulp ? 1.15 : 2.5
                let speed = e.kind == .wake ? 9.0 : e.kind == .landing ? 15.0 : e.kind == .gulp ? 13.0 : 35.0
                pulses.append(.init(id: serial, kind: e.kind, point: e.point, strength: e.strength * pow(0.64, Double(i)), direction: e.direction,
                                    life: life, speed: speed, age: -Double(i) * 0.14))
            }
            if reduceMotion { continue }
            let count = e.kind == .touch ? 6 : e.kind == .feed ? 4 : e.kind == .landing ? 2 : e.kind == .gulp ? 3 : 0
            for i in 0..<count {
                serial += 1
                let angle = random * .pi * 2, speed = 10 + random * 24
                let kind: WatchWaterParticle.Kind = e.kind == .gulp ? (i == 0 ? .crumb : .bubble) : .spray
                particles.append(.init(id: serial, kind: kind, point: e.point, velocity: SIMD2(cos(angle), sin(angle)) * speed,
                                       height: kind == .bubble ? 1.5 : 3 + random * 6, size: kind == .crumb ? 1.7 : 0.8 + random * 0.8,
                                       life: kind == .bubble ? 0.65 : 0.35 + random * 0.16))
            }
        }
        if pulses.count > 24 { pulses.removeFirst(pulses.count - 24) }
        if particles.count > 72 { particles.removeFirst(particles.count - 72) }
    }
    func advance(_ delta: Double) {
        let dt = delta.isFinite ? min(0.1, max(0, delta)) : 0
        for i in pulses.indices { pulses[i].age += dt }
        for i in particles.indices { particles[i].age += dt }
        pulses.removeAll { $0.age >= $0.life }; particles.removeAll { $0.age >= $0.life }
    }
    var shaderPulses: [WatchWaterPulse] {
        Array(pulses.filter { $0.age >= 0 && $0.kind != .wake }.sorted { $0.opacity > $1.opacity }.prefix(8))
    }
    func displacement(at point: CGPoint, size: CGSize) -> SIMD2<Double> {
        var result = SIMD2<Double>.zero
        for wave in shaderPulses {
            let d = SIMD2(Double(point.x - wave.point.x) * Double(size.width), Double(point.y - wave.point.y) * Double(size.height))
            let radius = hypot(d.x, d.y), offset = radius - wave.radius
            let magnitude = sin(offset * 1.15) * exp(-abs(offset) * 0.23) * wave.opacity * 0.7
            result += d / max(1, radius) * magnitude
        }
        return result
    }
}

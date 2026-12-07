import Foundation

struct Koi {
    let style: Int
    var size: Double
    var species = "koi"
    var color: String?
    let cruise: Double
    let reaction: Double
    var x: Double
    var y: Double
    var angle: Double
    var phase: Double
    var flee = 0.0
    var escapeAngle = 0.0
    var v = 0.0
    var turn = 0.0
    var thrust = 0.0
    var amplitude = 0.2
    var beating = false
    var depth = 0.4
    var depthGoal = 0.4
    var goal = SIMD2<Double>(0.5, 0.5)
    var goalTime = 0.0
    var spine: [SIMD2<Double>] = []
    var wakeTimer = 0.0
}
struct Food: Identifiable {
    let id = UUID()
    var point: CGPoint
    var age = 0.0
    var origin: CGPoint? = nil
    var velocity = SIMD2<Double>.zero
    var drift = 0.0
    var landingTime = 0.18
    var landed = false
}

/// The app's head-led spine and travelling wave, in top-down scene coordinates.
enum WatchFishGeometry {
    static let segments = 16
    static let width = 96.0, height = 28.0, length = 92.0, nose = 34.0
    static func wrap(_ value: Double) -> Double { atan2(sin(value), cos(value)) }
    static func clamp(_ x: Double, _ a: Double, _ b: Double) -> Double { min(b, max(a, x)) }
    static func pose(_ f: Koi, scale: Double, reduceMotion: Bool = false) -> [SIMD2<Double>] {
        guard f.spine.count == segments + 1 else { return [] }
        var points = f.spine
        for i in 0...segments {
            let a = max(0, i - 1), b = min(segments, i + 1), tangent = f.spine[a] - f.spine[b]
            let magnitude = max(0.0001, hypot(tangent.x, tangent.y)), u = Double(i) / Double(segments)
            let envelope = 0.05 + 0.95 * pow(max(0, (u - 0.2) / 0.8), 1.5)
            let lateral = f.amplitude * 6.4 * scale * envelope * sin(f.phase - u * 5.4) * (reduceMotion ? 0.35 : 1)
            points[i] += SIMD2(-tangent.y / magnitude, tangent.x / magnitude) * lateral
        }
        return points
    }
    static func normal(_ points: [SIMD2<Double>], _ i: Int) -> SIMD2<Double> {
        let tangent = points[max(0, i - 1)] - points[min(segments, i + 1)]
        return SIMD2(-tangent.y, tangent.x) / max(0.0001, hypot(tangent.x, tangent.y))
    }
    /// Bottom-left row first, matching SpriteKit's texture/warp coordinate convention.
    static func grid(_ f: Koi, scale: Double, center: SIMD2<Double>, reduceMotion: Bool = false) -> [SIMD2<Float>] {
        let points = pose(f, scale: scale, reduceMotion: reduceMotion)
        guard points.count == segments + 1 else { return [] }
        let c = cos(f.angle), s = sin(f.angle)
        var vertices: [SIMD2<Float>] = []
        for row in 0...1 {
            for column in 0...segments {
                let sourceX = -60 + Double(column) * width / Double(segments)
                let t = (nose - sourceX) / length * Double(segments)
                let i = min(segments - 1, max(0, Int(floor(t)))), u = t - Double(i)
                let p = points[i] + (points[i + 1] - points[i]) * u
                let n = normal(points, min(segments, max(0, Int(t.rounded()))))
                let offset = p + n * ((row == 0 ? 1 : -1) * height * 0.5 * scale) - center
                let localX = offset.x * c + offset.y * s, localY = offset.x * s - offset.y * c
                vertices.append(SIMD2(Float(0.625 + localX / (width * scale)), Float(0.5 + localY / (height * scale))))
            }
        }
        return vertices
    }
}

/// Native port of the app's steering, beat-and-glide propulsion, mouth targeting and spine following.
final class WatchPond {
    static let pelletsPerMeal = 9
    static let foodLimit = 54
    var fish: [Koi] = []
    var food: [Food] = []
    var ripple: CGPoint?
    var rippleAge = 2.0
    private(set) var eaten = 0
    private(set) var time = 0.0
    private(set) var width = 208.0
    private(set) var height = 252.0
    private var last: Date?
    private var randomState: UInt64
    private var waterEvents: [WatchWaterEvent] = []
    private func emit(_ event: WatchWaterEvent) {
        if waterEvents.count >= 128 { waterEvents.removeFirst() }
        waterEvents.append(event)
    }
    func drainWaterEvents() -> [WatchWaterEvent] { let pending = waterEvents; waterEvents.removeAll(keepingCapacity: true); return pending }
    private var random: Double {
        randomState = (randomState &* 1664525 &+ 1013904223) & 0xffffffff
        return Double(randomState) / 4294967296
    }
    init(seed: UInt64 = 42) {
        randomState = seed
        for i in 0..<8 {
            var f = Koi(style: i, size: i % 3 == 0 ? 0.58 : 0.48, cruise: 0.3 + random * 0.2,
                        reaction: 0.15 + random * 0.6, x: 0.2 + Double(i % 4) * 0.19 + (random - 0.5) * 0.05,
                        y: 0.27 + Double(i / 4) * 0.36 + (random - 0.5) * 0.09, angle: Double(i) * 1.7, phase: Double(i) * 0.93)
            f.depth = 0.2 + random * 0.5; f.depthGoal = f.depth
            updateSpine(&f); fish.append(f)
        }
    }
    func schoolPlans(catalog: [WatchSpecies]) -> [WatchFishPlan] {
        catalog.map { info in
            let group = fish.filter { $0.species == info.id }
            let size = group.isEmpty ? 1 : group.reduce(0) { $0 + $1.size } / Double(group.count) / info.watchSize
            return .init(id: info.id, count: group.count, size: min(5,max(0.5,(size*100).rounded()/100)), color: group.first?.color)
        }
    }
    func restoreSchool(_ records: [WatchFishRecord], catalog: [WatchSpecies]) throws {
        guard WatchSchoolStore.valid(records, catalog: catalog) else { throw WatchSchoolError.invalid }
        fish = records.map { record in
            let info = catalog.first { $0.id == record.species }!
            var f = makeFish(style: record.style, info: info, size: record.size)
            f.color = record.color; return f
        }
    }
    private func makeFish(style: Int, info: WatchSpecies, size: Double) -> Koi {
        var f = Koi(style: style, size: size, species: info.id, cruise: (0.3 + random * 0.2) * info.cruise,
                    reaction: 0.15 + random * 0.6, x: 0.2 + random * 0.6, y: 0.2 + random * 0.6,
                    angle: random * .pi * 2, phase: random * .pi * 2)
        f.depth = 0.2 + random * 0.5; f.depthGoal = f.depth; updateSpine(&f); return f
    }
    func applySchool(_ plans: [WatchFishPlan], catalog: [WatchSpecies]) throws {
        guard plans.count == catalog.count, Set(plans.map(\.id)) == Set(catalog.map(\.id)),
              plans.allSatisfy({ $0.count >= 0 && $0.count <= WatchSchoolStore.limit && $0.size.isFinite && (0.5...5).contains($0.size) && WatchFishColor.valid($0.color) }) else { throw WatchSchoolError.invalid }
        guard plans.reduce(0, { $0 + $1.count }) <= WatchSchoolStore.limit else { throw WatchSchoolError.capacity }
        var next: [Koi] = [], serial = (fish.map(\.style).max() ?? -1) + 1
        for info in catalog {
            let plan = plans.first { $0.id == info.id }!
            var group = Array(fish.filter { $0.species == info.id }.prefix(plan.count))
            for i in group.indices {
                if plan.resize { group[i].size = info.watchSize * plan.size; group[i].spine = []; updateSpine(&group[i]) }
                if plan.recolor { group[i].color = plan.color }
            }
            while group.count < plan.count {
                var f = makeFish(style: serial, info: info, size: info.watchSize * plan.size)
                f.color = plan.color; group.append(f); serial += 1
            }
            next += group
        }
        fish = next
    }
    var scaleReference = 208.0
    func scale(for f: Koi) -> Double { f.size * min(width, height) / scaleReference }
    func setViewport(_ size: CGSize) {
        let w = Double(size.width), h = Double(size.height)
        guard w.isFinite, h.isFinite, w > 30, h > 30, abs(w - width) > 0.1 || abs(h - height) > 0.1 else { return }
        width = w; height = h
        for i in fish.indices { fish[i].spine = []; updateSpine(&fish[i]) }
    }
    func resetClock() { last = nil }
    @discardableResult func tap(at point: CGPoint, feedOn: Bool) -> Bool {
        guard point.x.isFinite, point.y.isFinite else { return false }
        let p = CGPoint(x: min(1, max(0, point.x)), y: min(1, max(0, point.y)))
        ripple = p; rippleAge = 0
        if !feedOn {
            emit(.init(kind: .touch, point: p))
            for i in fish.indices {
                let dx = fish[i].x - Double(p.x), dy = fish[i].y - Double(p.y), distance = hypot(dx, dy)
                if distance < 0.4 {
                    fish[i].flee = 0.65 + (1 - distance / 0.4) * 0.4
                    fish[i].escapeAngle = distance < 0.001 ? fish[i].angle + .pi / 2 : atan2(dy * height, dx * width)
                    fish[i].v = max(fish[i].v, 92 * scale(for: fish[i]) * 0.8)
                }
            }
            return false
        }
        guard food.count + Self.pelletsPerMeal <= Self.foodLimit else { emit(.init(kind: .touch, point: p, strength: 0.3)); return false }
        emit(.init(kind: .feed, point: p, strength: 0.8))
        for _ in 0..<Self.pelletsPerMeal {
            let angle = random * .pi * 2, radius = sqrt(random) * 0.055
            var pellet = Food(point: CGPoint(x: min(0.95, max(0.05, Double(p.x) + cos(angle) * radius)),
                                            y: min(0.95, max(0.05, Double(p.y) + sin(angle) * radius))))
            pellet.origin = p; pellet.velocity = SIMD2(cos(angle), sin(angle)) * radius * 0.8
            pellet.drift = random * .pi * 2; pellet.landingTime = 0.12 + random * 0.16
            food.append(pellet)
        }
        return true
    }
    func step(_ date: Date, speed: Double, reduceMotion: Bool) {
        guard let previous = last else { last = date; return }
        last = date
        let dt = WatchFishGeometry.clamp(date.timeIntervalSince(previous), 0, 0.05)
        time += dt; rippleAge += dt
        for i in food.indices {
            food[i].age += dt
            if food[i].age >= food[i].landingTime {
                if !food[i].landed { food[i].landed = true; emit(.init(kind: .landing, point: food[i].point, strength: 0.22)) }
                food[i].velocity *= exp(-dt * 1.8)
                food[i].point.x = min(0.96, max(0.04, food[i].point.x + (food[i].velocity.x + sin(time * 0.35 + food[i].drift) * 0.0015) * dt))
                food[i].point.y = min(0.96, max(0.04, food[i].point.y + (food[i].velocity.y + cos(time * 0.29 + food[i].drift) * 0.0015) * dt))
            }
        }
        food.removeAll { $0.age > 16 }
        let sdt = dt * WatchFishGeometry.clamp(speed.isFinite ? speed : 1, 0.3, 2) * (reduceMotion ? 0.4 : 1)
        let neighbours = fish
        for i in fish.indices { var f = fish[i]; swim(&f, sdt, neighbours); fish[i] = f }
    }
    private func swim(_ f: inout Koi, _ dt: Double, _ neighbours: [Koi]) {
        let clamp = WatchFishGeometry.clamp, wrap = WatchFishGeometry.wrap
        let scale = scale(for: f), length = 92 * scale
        var x = f.x * width, y = f.y * height
        let c = cos(f.angle), s = sin(f.angle), mouth = SIMD2(x + c * 34 * scale, y + s * 34 * scale)
        var nearest: Int?, distance = Double.infinity
        for i in food.indices {
            let d = hypot(Double(food[i].point.x) * width - mouth.x, Double(food[i].point.y) * height - mouth.y)
            if d < distance && food[i].age > food[i].landingTime + f.reaction + d / 650 { nearest = i; distance = d }
        }
        var gx = c, gy = s, want = f.cruise * length, turnGain = 2.0, maxTurn = 1.3, separation = 2.4, bounds = 3.0
        f.flee = max(0, f.flee - dt)
        if f.flee > 0 {
            gx = cos(f.escapeAngle); gy = sin(f.escapeAngle); want = 2.6 * length; turnGain = 9; maxTurn = 7
        } else if let index = nearest {
            let dx = Double(food[index].point.x) * width - x, dy = Double(food[index].point.y) * height - y, d = max(0.001, hypot(dx, dy))
            let error = abs(wrap(atan2(dy, dx) - f.angle))
            gx = dx / d; gy = dy / d
            want = clamp(distance / length * 1.3, 0.25, 2.2) * length * max(0.12, pow(cos(min(error, .pi / 2)), 2))
            if d < 34 * scale * 1.15 && error > 0.6 { gx = c; gy = s; want = 0.7 * length }
            turnGain = 4.5; maxTurn = 3.4; separation = 1.1; bounds = 0.8; f.depthGoal = 0.04
            if distance < max(2.6, 7 * scale) {
                emit(.init(kind: .gulp, point: CGPoint(x: mouth.x / width, y: mouth.y / height), strength: 0.5))
                food.remove(at: index); eaten += 1
            }
        } else {
            f.goalTime -= dt
            if f.goalTime <= 0 || hypot(f.goal.x * width - x, f.goal.y * height - y) < length * 1.3 {
                var score = -Double.infinity
                for _ in 0..<8 {
                    let p = SIMD2(0.17 + random * 0.66, 0.17 + random * 0.66), dx = p.x * width - x, dy = p.y * height - y
                    let candidate = -abs(wrap(atan2(dy, dx) - f.angle)) * 1.2 + min(hypot(dx, dy), min(width, height) * 0.6) / min(width, height) * 2 + random * 0.6
                    if candidate > score { score = candidate; f.goal = p }
                }
                f.goalTime = 7 + random * 12
            }
            let heading = atan2(f.goal.y * height - y, f.goal.x * width - x) + sin(time * 0.21 + Double(f.style) * 1.3) * 0.45
            gx = cos(heading); gy = sin(heading)
            if random < dt * 0.025 { f.depthGoal = 0.15 + random * 0.65 }
        }
        var sx = 0.0, sy = 0.0
        for other in neighbours where other.style != f.style {
            let dx = other.x * width - x, dy = other.y * height - y, d = hypot(dx, dy)
            let radius = (length + 92 * self.scale(for: other)) * 0.52
            if d > 0.001 && d < radius { let k = pow(1 - d / radius, 2); sx -= dx / d * k; sy -= dy / d * k }
        }
        let mx = min(width * 0.1 + length * 0.3, width * 0.3), my = min(height * 0.1 + length * 0.3, height * 0.3)
        let lx = x + c * length * 1.2, ly = y + s * length * 1.2
        let bx = lx < mx ? (mx - lx) / mx : lx > width - mx ? (width - mx - lx) / mx : 0
        let by = ly < my ? (my - ly) / my : ly > height - my ? (height - my - ly) / my : 0
        let desired = atan2(gy + sy * separation + by * bounds, gx + sx * separation + bx * bounds)
        f.turn += (clamp(wrap(desired - f.angle) * turnGain, -maxTurn, maxTurn) - f.turn) * min(1, dt * (f.flee > 0 ? 14 : 4))
        f.angle = wrap(f.angle + f.turn * dt)
        if f.v < want * 0.8 { f.beating = true } else if f.v > want * 1.15 { f.beating = false }
        f.thrust += ((f.beating ? 1 : 0) - f.thrust) * min(1, dt * 6)
        if f.beating { f.v += (want * 1.25 - f.v) * (1 - exp(-dt * 2.4 * f.thrust)) }
        else { f.v *= exp(-dt * (f.v > want * 1.6 ? 1.6 : 0.5)) }
        f.v *= exp(-dt * abs(f.turn) * 0.25)
        let bodySpeed = f.v / length
        f.phase = (f.phase + dt * .pi * 2 * (0.45 + f.thrust * (1.1 + 1.3 * min(2.5, bodySpeed)) + abs(f.turn) * 0.35)).truncatingRemainder(dividingBy: .pi * 2000)
        f.amplitude += ((0.14 + 0.86 * f.thrust * min(1, 0.5 + bodySpeed * 0.6) + min(0.4, abs(f.turn) * 0.25)) - f.amplitude) * min(1, dt * 3)
        x += cos(f.angle) * f.v * dt; y += sin(f.angle) * f.v * dt
        f.x = clamp(x / width, 0.04, 0.96); f.y = clamp(y / height, 0.04, 0.96)
        f.depth += (f.depthGoal - f.depth) * min(1, dt * (nearest != nil ? 1.2 : 0.35))
        updateSpine(&f)
        f.wakeTimer -= dt
        if f.depth < 0.3 && f.v / length > 0.25 && f.wakeTimer <= 0 {
            let tail = f.spine[15]
            emit(.init(kind: .wake, point: CGPoint(x: tail.x / width, y: tail.y / height), strength: 0.12 * (1 - f.depth / 0.35), direction: f.angle))
            f.wakeTimer = 0.2 + random * 0.12
        }
    }
    private func updateSpine(_ f: inout Koi) {
        let scale = scale(for: f), segment = 92 / 16 * scale, direction = SIMD2(cos(f.angle), sin(f.angle))
        let head = SIMD2(f.x * width, f.y * height) + direction * (34 * scale)
        if f.spine.count != 17 || hypot(f.spine[0].x - head.x, f.spine[0].y - head.y) > segment * 4 {
            f.spine = (0...16).map { head - direction * (Double($0) * segment) }
        }
        for i in 0...5 { f.spine[i] = head - direction * (Double(i) * segment) }
        var previous = f.angle
        for i in 6...16 {
            let p = f.spine[i - 1], delta = p - f.spine[i], limit = 0.1 + 0.16 * Double(i) / 16
            let angle = previous + WatchFishGeometry.clamp(WatchFishGeometry.wrap(atan2(delta.y, delta.x) - previous), -limit, limit)
            f.spine[i] = p - SIMD2(cos(angle), sin(angle)) * segment; previous = angle
        }
    }
}

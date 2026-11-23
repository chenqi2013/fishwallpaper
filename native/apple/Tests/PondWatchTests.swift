import Foundation

@main
struct PondWatchTests {
    static func main() throws {
        func expect(_ value: Bool, _ message: String) { precondition(value, message) }
        let standard = PondInteractionSettings()
        expect(standard.feedOn && standard.speed == 1 && !standard.night && standard.background == "coral", "Fresh Watch matches phone defaults")
        let off = PondInteractionSettings(webSave: #"{"settings":{"feedOn":false,"speed":1.4,"night":true,"background":"cenote"}}"#)!
        expect(!off.feedOn && off.speed == 1.4 && off.night && off.background == "cenote", "Parse phone preferences")
        let limits = PondInteractionSettings(webSave: #"{"settings":{"speed":99,"background":"invalid"}}"#)!
        expect(limits.speed == 2 && limits.background == "coral" && limits.feedOn, "Validate incoming preferences")
        expect(PondInteractionSettings(webSave: "invalid") == nil && PondInteractionSettings(webSave: "{}") == nil, "Reject malformed phone saves")
        expect(PondInteractionSettings.backgrounds.count == 20, "All selected backgrounds supported")

        let suite = "aqualume-watch-tests-\(UUID().uuidString)", defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let cache = PondSettingsCache(defaults: defaults)
        expect(cache.publish(off, now: 200), "Publish first settings")
        expect(!cache.publish(off, now: 300) && cache.latest?.revision == 200, "Do not resend unchanged auto-saves")
        let encoded = try JSONEncoder().encode(cache.latest!)
        expect(try JSONDecoder().decode(PondSettingsUpdate.self, from: encoded).settings == off, "Context data round trip")
        let reopened = PondSettingsCache(defaults: defaults)
        expect(reopened.latest?.settings == off, "Use latest preferences offline after relaunch")
        expect(!reopened.accept(.init(revision: 100, settings: standard)), "Delayed context cannot undo a live update")
        expect(!reopened.accept(.init(revision: 200, settings: standard)), "Duplicate revision is ignored")
        expect(reopened.publish(standard, now: 150) && reopened.latest!.revision > 200, "Phone revision stays monotonic if clock changes")
        var invalid = standard; invalid.speed = .nan
        expect(!reopened.accept(.init(revision: 400, settings: invalid)), "Invalid preferences do not replace cached settings")

        let pond = WatchPond(), point = CGPoint(x: pond.fish[0].x, y: pond.fish[0].y)
        expect(pond.tap(at: point, feedOn: true) && pond.food.count == 6, "Feed-enabled tap scatters food")
        let count = pond.food.count, eaten = pond.eaten
        expect(!pond.tap(at: point, feedOn: false), "Teasing is not a meal")
        expect(pond.food.count == count && pond.eaten == eaten && pond.fish[0].flee > 0, "Teasing preserves food and meal counts, startles nearby fish")
        expect(pond.ripple != nil && pond.rippleAge == 0, "Teasing creates a water ripple")
        let before = pond.fish[0], date = Date()
        for i in 0...20 { pond.step(date.addingTimeInterval(Double(i) * 0.025), speed: off.speed, reduceMotion: false) }
        let after = pond.fish[0]
        expect(hypot(after.x - before.x, after.y - before.y) > 0.05 && after.angle != before.angle, "Nearby fish turns and swims away")
        expect(!pond.tap(at: CGPoint(x: Double.nan, y: 0), feedOn: true), "Ignore nonfinite tap coordinates")
        for _ in 0..<30 { pond.tap(at: point, feedOn: true) }
        expect(pond.food.count <= 42, "Repeated taps keep a bounded number of pellets")
        for i in 21...2000 { pond.step(date.addingTimeInterval(Double(i) * 0.025), speed: 2, reduceMotion: false) }
        expect(pond.fish.allSatisfy { $0.x.isFinite && $0.y.isFinite && (0.04...0.96).contains($0.x) && (0.04...0.96).contains($0.y) }, "Feeding and teasing preserve bounded swimming")
        // A straight fish must map exactly to the original texture, including its mouth anchor.
        let straight = WatchPond(); var specimen = straight.fish[0]; specimen.amplitude = 0
        let scale = straight.scale(for: specimen), center = SIMD2(specimen.x * straight.width, specimen.y * straight.height)
        let mesh = WatchFishGeometry.grid(specimen, scale: scale, center: center)
        expect(mesh.count == 34, "One continuous 16-section mesh")
        for row in 0...1 { for col in 0...16 {
            let vertex = mesh[row * 17 + col]
            expect(abs(Double(vertex.x) - Double(col) / 16) < 0.0001 && abs(Double(vertex.y) - Double(row)) < 0.0001, "Straight mesh preserves app texture proportions and mouth position")
        } }
        specimen.amplitude = 1; specimen.phase = .pi + 0.6
        let flex = WatchFishGeometry.pose(specimen, scale: scale)
        expect(hypot(flex[0].x - specimen.spine[0].x, flex[0].y - specimen.spine[0].y) < scale * 0.33, "Head stays stable")
        expect(hypot(flex[16].x - specimen.spine[16].x, flex[16].y - specimen.spine[16].y) > scale, "Wave travels into the tail")

        for frame in 0...2400 {
            if frame % 400 == 0 { straight.tap(at: CGPoint(x: 0.5, y: 0.5), feedOn: frame % 800 == 0) }
            straight.step(date.addingTimeInterval(Double(frame) / 30), speed: frame % 500 < 250 ? 0.3 : 2, reduceMotion: false)
            if frame % 60 == 0 { for f in straight.fish {
                let s = straight.scale(for: f), expected = 92 / 16 * s
                for i in 1...16 { let d = f.spine[i] - f.spine[i - 1]; expect(abs(hypot(d.x, d.y) - expected) < 0.00001, "Turning does not stretch the spine") }
                let shape = WatchFishGeometry.grid(f, scale: s, center: SIMD2(f.x * straight.width, f.y * straight.height))
                expect(shape.allSatisfy { $0.x.isFinite && $0.y.isFinite }, "Warp stays finite through turns and acceleration")
            } }
        }
        let single = WatchPond(); single.fish = [single.fish[0]]
        let f = single.fish[0], s = single.scale(for: f)
        single.food = [Food(point: CGPoint(x: f.x + cos(f.angle) * 34 * s / single.width, y: f.y + sin(f.angle) * 34 * s / single.height), age: 1)]
        single.step(date, speed: 1, reduceMotion: false); single.step(date.addingTimeInterval(1.0 / 30), speed: 1, reduceMotion: false)
        expect(single.eaten == 1 && single.food.isEmpty, "Pellet is consumed at the fish mouth exactly once")
        let meal = WatchPond(); meal.tap(at: CGPoint(x: 0.5, y: 0.5), feedOn: true)
        for i in 0...450 { meal.step(date.addingTimeInterval(Double(i) / 30), speed: 1, reduceMotion: false) }
        expect(meal.eaten == 6, "Fish pursue and consume the whole meal before it expires")
        let positions = meal.fish.map { SIMD2($0.x, $0.y) }; meal.resetClock(); meal.step(date.addingTimeInterval(3600), speed: 1, reduceMotion: false)
        expect(meal.fish.map { SIMD2($0.x, $0.y) } == positions, "Resume does not teleport the fish")
        meal.setViewport(CGSize(width: 184, height: 224)); expect(meal.fish.allSatisfy { $0.spine.count == 17 }, "Smaller watch rebuilds the spine")
        print("PASS: phone sync, offline cache, feeding, teasing, mouth targeting, 16-section mesh, rigid head, flexible tail, bounded swimming, complete meal, pause/resume, small watch")
    }
}

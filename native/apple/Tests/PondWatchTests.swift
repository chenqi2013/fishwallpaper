import Foundation
import CoreGraphics

@main
struct PondWatchTests {
    static func main() throws {
        func expect(_ value: Bool, _ message: String) { precondition(value, message) }
        let standard = PondInteractionSettings()
        expect(standard.feedOn && standard.speed == 1 && !standard.night && standard.background == "crystal", "Fresh Watch matches phone defaults")
        let off = PondInteractionSettings(webSave: #"{"settings":{"feedOn":false,"speed":1.4,"night":true,"background":"cenote"}}"#)!
        expect(!off.feedOn && off.speed == 1.4 && off.night && off.background == "cenote", "Parse phone preferences")
        let limits = PondInteractionSettings(webSave: #"{"settings":{"speed":99,"background":"invalid"}}"#)!
        expect(limits.speed == 2 && limits.background == "crystal" && limits.feedOn, "Validate incoming preferences")
        expect(PondInteractionSettings(webSave: "invalid") == nil && PondInteractionSettings(webSave: "{}") == nil, "Reject malformed phone saves")
        expect(PondInteractionSettings.backgrounds.count == 60, "All selected backgrounds supported")
        for id in PondInteractionSettings.backgrounds {
            let selected = PondInteractionSettings(webSave: "{\"settings\":{\"background\":\"\(id)\"}}")!
            expect(selected.background == id && selected.isValid, "Every series background survives phone-to-watch parsing")
        }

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
        expect(pond.tap(at: point, feedOn: true) && pond.food.count == WatchPond.pelletsPerMeal, "Feed-enabled tap scatters food")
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
        expect(pond.food.count <= WatchPond.foodLimit, "Repeated taps keep a bounded number of pellets")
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
        expect(meal.eaten == WatchPond.pelletsPerMeal, "Fish pursue and consume the whole meal before it expires")
        let positions = meal.fish.map { SIMD2($0.x, $0.y) }; meal.resetClock(); meal.step(date.addingTimeInterval(3600), speed: 1, reduceMotion: false)
        expect(meal.fish.map { SIMD2($0.x, $0.y) } == positions, "Resume does not teleport the fish")
        meal.setViewport(CGSize(width: 184, height: 224)); expect(meal.fish.allSatisfy { $0.spine.count == 17 }, "Smaller watch rebuilds the spine")
        let feedback = WatchPond(); _ = feedback.drainWaterEvents()
        feedback.tap(at: CGPoint(x: 0.5, y: 0.5), feedOn: true)
        expect(feedback.food.count == 9 && feedback.drainWaterEvents().filter { $0.kind == .feed }.count == 1, "One meal matches App's nine grains and emits one feed impact")
        expect(feedback.drainWaterEvents().isEmpty, "Water events are consumed once")
        let ids = feedback.food.map(\.id), initialFood = feedback.food.map(\.point)
        for i in 0...12 { feedback.step(date.addingTimeInterval(Double(i) / 30), speed: 1, reduceMotion: false) }
        let impacts = feedback.drainWaterEvents().filter { $0.kind == .landing }
        expect(impacts.count == 9 && feedback.food.allSatisfy(\.landed), "Every grain has one landing ripple")
        expect(feedback.food.contains { grain in if let i = ids.firstIndex(of: grain.id) { return grain.point != initialFood[i] }; return false }, "Landed food gently drifts")
        let unchangedFood = feedback.food.count
        feedback.tap(at: CGPoint(x: 0.5, y: 0.5), feedOn: false)
        let touch = feedback.drainWaterEvents()
        expect(feedback.food.count == unchangedFood && touch.contains { $0.kind == .touch } && !touch.contains { $0.kind == .feed }, "Teasing gives water feedback without a meal")
        let fx = WatchSurfaceEffects(); fx.ingest([.init(kind: .touch, point: CGPoint(x: 0.5,y: 0.5))], reduceMotion: false)
        expect(fx.pulses.count == 3 && fx.particles.count == 6, "Tap creates delayed concentric waves and spray")
        let beforeRadius = fx.pulses[0].radius; fx.advance(0.1)
        expect(fx.pulses[0].radius > beforeRadius && fx.particles.allSatisfy { $0.offset().x.isFinite && $0.offset().y.isFinite }, "Waves expand and droplets have finite trajectories")
        fx.ingest(Array(repeating: .init(kind: .feed, point: CGPoint(x: 0.5,y: 0.5)), count: 200), reduceMotion: false)
        expect(fx.pulses.count <= 24 && fx.particles.count <= 72 && fx.shaderPulses.count <= 8, "Rapid taps have bounded effects and shader load")
        for _ in 0..<50 { fx.advance(0.1) }; expect(fx.pulses.isEmpty && fx.particles.isEmpty, "Transient effects expire completely")
        let calm = WatchSurfaceEffects(); calm.ingest([.init(kind: .touch, point: .zero),.init(kind: .wake, point: .zero)], reduceMotion: true)
        expect(calm.pulses.count == 1 && calm.particles.isEmpty, "Reduce Motion keeps feedback without continuous spray or wakes")
        let gulp = WatchSurfaceEffects(); gulp.ingest([.init(kind: .gulp, point: CGPoint(x: 0.5,y: 0.5))], reduceMotion: false)
        expect(gulp.particles.contains { $0.kind == .crumb } && gulp.particles.contains { $0.kind == .bubble }, "Swallowing gives small crumbs and bubble feedback")
        struct Catalog: Decodable { let species: [WatchSpecies] }
        let catalogFile = ProcessInfo.processInfo.environment["POND_WATCH_CATALOG"] ?? "assets/watch-fish/manifest.json"
        let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: URL(fileURLWithPath: catalogFile))).species
        expect(catalog.count == 41, "Watch can edit every App fish species")
        let editable = WatchPond(), firstKoi = editable.fish[0]
        var plans = editable.schoolPlans(catalog: catalog)
        expect(plans.reduce(0) { $0 + $1.count } == 8, "Existing eight koi are preserved before any edits")
        for i in plans.indices { plans[i].count = plans[i].id == "koi" ? 3 : plans[i].id == "goldfish" ? 2 : plans[i].id == "neon" ? 1 : 0 }
        let gold = plans.firstIndex { $0.id == "goldfish" }!
        plans[gold].size = 5; plans[gold].resize = true; plans[gold].color = "#457bdd"; plans[gold].recolor = true
        try editable.applySchool(plans, catalog: catalog)
        expect(editable.fish.count == 6 && Set(editable.fish.map(\.style)).count == 6, "Species/count edits retain unique fish identities")
        expect(editable.fish[0].style == firstKoi.style && editable.fish[0].size == firstKoi.size && editable.fish[0].x == firstKoi.x, "Untouched fish keep their identity, size and position")
        expect(editable.fish.filter { $0.species == "goldfish" }.allSatisfy { $0.color == "#457bdd" && $0.size == catalog[gold].watchSize * 5 }, "Size and color apply to the selected species")
        let local = WatchSchoolStore(defaults: defaults); defaults.set(17, forKey: "feedCount")
        try local.save(editable.fish, catalog: catalog)
        let stored = local.load(catalog: catalog)!, restored = WatchPond()
        try restored.restoreSchool(stored, catalog: catalog)
        expect(restored.fish.map { WatchFishRecord(style: $0.style, species: $0.species, size: $0.size, color: $0.color) } == stored, "Species, quantities, sizes and colors survive restart")
        expect(defaults.integer(forKey: "feedCount") == 17 && reopened.latest?.settings == standard, "Local fish edits do not overwrite feed counts or phone companion preferences")
        let beforeInvalid = editable.fish.map(\.style)
        var invalidPlans = plans; invalidPlans[0].count = WatchSchoolStore.limit
        do { try editable.applySchool(invalidPlans, catalog: catalog); fatalError("Over-capacity plan accepted") } catch is WatchSchoolError {}
        invalidPlans = plans; invalidPlans[gold].color = "invalid"
        do { try editable.applySchool(invalidPlans, catalog: catalog); fatalError("Invalid color accepted") } catch is WatchSchoolError {}
        expect(editable.fish.map(\.style) == beforeInvalid, "Invalid plans leave the live school untouched")
        for i in plans.indices { plans[i].count = 0 }
        try editable.applySchool(plans, catalog: catalog); try local.save(editable.fish, catalog: catalog)
        expect(local.load(catalog: catalog) == [], "Explicitly empty school survives restart without repopulating")
        for scale in [0.5, 5.0] {
            for start in stride(from: 0, to: catalog.count, by: WatchSchoolStore.limit) {
                var batch = restored.schoolPlans(catalog: catalog)
                for i in batch.indices { batch[i].count = (start..<min(catalog.count,start+WatchSchoolStore.limit)).contains(i) ? 1 : 0; batch[i].size = scale; batch[i].resize = true }
                try restored.applySchool(batch, catalog: catalog); restored.resetClock()
                for i in 0...90 { restored.step(date.addingTimeInterval(Double(i)/30), speed: 2, reduceMotion: false) }
                expect(restored.fish.allSatisfy { f in WatchFishGeometry.grid(f, scale: restored.scale(for: f), center: SIMD2(f.x*restored.width,f.y*restored.height)).allSatisfy { $0.x.isFinite && $0.y.isFinite } }, "All species at both scale limits swim with finite geometry")
            }
        }
        for color in ["#000000", "#ffffff", "#457bdd", "#ee3344"] {
            expect(WatchFishColor.hex(WatchFishColor.hsv(color)) == color, "Color controls round-trip RGB/HSV without shifts")
        }
        print("PASS: phone sync, realistic fish, mouth feeding, 9-grain scatter and drift, one-shot landing events, concentric waves, spray, bubbles, bounded effects, Reduce Motion")
    }
}

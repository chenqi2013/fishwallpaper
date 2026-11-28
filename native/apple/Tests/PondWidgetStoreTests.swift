import Foundation

@main
struct PondWidgetStoreTests {
    static func main() throws {
        func expect(_ value: Bool) { precondition(value) }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = PondWidgetStore(directory: folder)
        let today = Calendar.current.startOfDay(for: Date()).addingTimeInterval(12 * 3600)
        let day = PondWidgetStore.dayKey(today)
        func save(_ count: Int, acknowledged: Int = 0, date: String? = nil) throws -> String {
            let raw: [String: Any] = ["fish": [["name":"小满", "palette":2, "seed":42, "size":1.0]],
                "settings":["weather":"rain", "night":true, "background":"coral"],
                "daily":["date":date ?? day, "count":count],
                "widgetDaily":["date":date ?? day, "count":acknowledged]]
            return String(decoding: try JSONSerialization.data(withJSONObject: raw), as: UTF8.self)
        }
        let freshSnapshot = try store.snapshot(date: today)
        expect(!freshSnapshot.hasPond && freshSnapshot.background == "crystal")
        do { try store.feed(date: today); fatalError("Empty ponds must reject feeds") }
        catch PondWidgetStore.StoreError.missingPond { }
        let original = try save(4)
        try store.saveWeb(original, date: today)
        let snapshot = try store.snapshot(date: today)
        expect(snapshot.fish.first?.palette == 2 && snapshot.weather == "rain" && snapshot.night)
        expect(snapshot.background == "coral")
        // New species and size edits survive the shared store and trigger widget refreshes.
        var mixed = try JSONSerialization.jsonObject(with: Data(original.utf8)) as! [String: Any]
        var rows = mixed["fish"] as! [[String: Any]]
        rows[0]["species"] = "clownfish"; rows[0]["size"] = 0.45; rows[0]["color"] = "#457bdd"; mixed["fish"] = rows
        let mixedRaw = String(data: try JSONSerialization.data(withJSONObject: mixed), encoding: .utf8)!
        expect(try store.saveWeb(mixedRaw, date: today))
        let mixedSnapshot = try store.snapshot(date: today)
        expect(mixedSnapshot.fish[0].species == "clownfish" && mixedSnapshot.fish[0].size == 0.45 && mixedSnapshot.fish[0].color == "#457bdd")
        let newKinds = ["swordtail", "tigerbarb", "harlequin", "corydoras", "pearlgourami", "ram", "rainbow", "bluetang", "yellowtang", "royalgramma", "cardinal", "rummynose", "blackskirt", "ember", "whitecloud", "cherrybarb", "denison", "dwarfgourami", "honeygourami", "oscar", "arowana", "bristlenose", "clownloach", "glasscat", "emperor", "copperband", "banggai", "mandarin", "chromis", "firefish"]
        let newBackgrounds = ["dutch", "bonsai", "dragonstone", "mangrove", "cenote", "tidepool", "volcanic", "ruins", "sakura", "autumn", "pearl", "shipwreck", "crystal", "pottery", "seashell", "glassgarden", "reefroom", "foresttank", "neontank", "rocktank", "bamboo", "iris", "waterlily", "willow", "maplepond", "pebblepond", "fernpond", "lotusbud", "goldenpond", "moonpond", "springpond", "reedpond", "plumpond", "copperpond", "anemone", "seagrass", "bluecoral", "pinkreef", "seacave", "atoll", "lavareef", "sponge", "fanreef", "ambersea", "arcticsea", "paludarium", "pagodatank", "redplanttank", "rivertank", "terracetank"]
        mixed["fish"] = (0..<90).map { ["id":"new-\($0)", "name":"新伙伴", "species":newKinds[$0 % newKinds.count], "size":1.25, "color":"#457bdd"] as [String: Any] }
        for background in newBackgrounds {
            mixed["settings"] = ["background":background]
            try store.saveWeb(String(decoding: JSONSerialization.data(withJSONObject: mixed), as: UTF8.self), date: today)
            let expanded = try store.snapshot(date: today)
            expect(expanded.background == background && expanded.fish.count == 90)
            expect(expanded.fish.enumerated().allSatisfy { $0.element.species == newKinds[$0.offset % newKinds.count] && $0.element.color == "#457bdd" && $0.element.size == 1.25 })
        }
        expect(try store.saveWeb(original, date: today))
        expect(try store.snapshot(date: today).fish[0].species == "koi")
        try store.feed(date: today); try store.feed(date: today)
        expect(try store.snapshot(date: today).feedCount == 6)
        // A stale page save must not erase a widget feed.
        try store.saveWeb(original, date: today)
        expect(try store.snapshot(date: today).feedCount == 6)
        try store.saveWeb(save(6, acknowledged: 2), date: today)
        expect(try store.snapshot(date: today).feedCount == 6)
        // Main-app feeding after acknowledgement remains additive.
        try store.saveWeb(save(7, acknowledged: 2), date: today)
        try store.feed(date: today)
        expect(try store.snapshot(date: today).feedCount == 8)
        DispatchQueue.concurrentPerform(iterations: 80) { _ in try! store.feed(date: today) }
        expect(try store.snapshot(date: today).feedCount == 88)
        let reopened = PondWidgetStore(directory: folder)
        expect(try reopened.widgetFeedCount(date: today) == 83)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        expect(try reopened.snapshot(date: tomorrow).feedCount == 0)
        try reopened.feed(date: tomorrow)
        expect(try reopened.snapshot(date: tomorrow).feedCount == 1)
        // Upgrade a real pre-animation store without resetting fish or meal records.
        let legacyFolder = folder.appendingPathComponent("legacy")
        try FileManager.default.createDirectory(at: legacyFolder, withIntermediateDirectories: true)
        let legacy: [String: Any] = ["webSave": original, "widgetFeeds": [day: 2]]
        try JSONSerialization.data(withJSONObject: legacy).write(to: legacyFolder.appendingPathComponent("pond-widget.json"))
        let upgraded = PondWidgetStore(directory: legacyFolder)
        let beforeStir = try upgraded.snapshot(date: today)
        let afterStir = try upgraded.stir(date: today)
        expect(beforeStir.feedCount == 6 && beforeStir.motionRevision == 0)
        expect(afterStir.fish == beforeStir.fish && afterStir.feedCount == 6)
        expect(afterStir.motionRevision == 1 && afterStir.lastFeed == beforeStir.lastFeed)
        let afterFeed = try upgraded.feed(date: today)
        expect(afterFeed.feedCount == 7 && afterFeed.motionRevision == 2)
        expect(try upgraded.snapshot(date: today).motionRevision == 2)
        // Motion stays inside the pond, changes on every interaction, and turns without 360-degree jumps.
        expect(PondWidgetMotion.duration > 0 && PondWidgetMotion.duration <= 2)
        let frequency = sqrt(PondWidgetMotion.swimStiffness - pow(PondWidgetMotion.swimDamping / 2, 2))
        expect(frequency * PondWidgetMotion.duration / (2 * .pi) >= 3)
        for index in 0..<9 {
            for step in 0..<500 {
                let a = PondWidgetMotion(index: index, seed: 42, step: step)
                let b = PondWidgetMotion(index: index, seed: 42, step: step + 1)
                expect((0.15...0.85).contains(a.x) && (0.14...0.66).contains(a.y))
                expect(hypot(b.x - a.x, b.y - a.y) > 0.01)
                expect(hypot(b.x - a.x, b.y - a.y) < 0.15)
                expect(abs(b.angle - a.angle) < .pi / 2 && b.tailAngle != a.tailAngle)
            }
        }
        print("PASS: shared data, concurrent feeds, midnight, legacy migration, non-feeding stir, persistent motion, bounded swim poses")
    }
}

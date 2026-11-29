import Foundation
import Darwin

struct WidgetFish: Codable, Equatable {
    var id: String
    var name: String
    var palette: Int
    var seed: Double
    var size: Double
    var species: String = "koi"
    var color: String? = nil
}

struct PondWidgetSnapshot {
    var fish: [WidgetFish] = []
    var feedCount = 0
    var weather = "sunny"
    var night = false
    var lastFeed: Date?
    var hasPond = false
    var motionRevision = 0
    var background = "crystal"
    static var preview: Self {
        .init(fish: (0..<24).map { WidgetFish(id: "preview-\($0)", name: "锦鲤", palette: $0 % 7, seed: Double($0), size: 1) }, hasPond: true)
    }
}

/// Both processes update one file under a cross-process lock. Widget feeds have a separate,
/// monotonic daily counter, so a stale web save cannot erase a feed made on the Home Screen.
struct PondWidgetStore {
    static let kind = "BichiPondWidget"
    private let directory: URL?
    init(directory: URL) { self.directory = directory }
    init() {
        let group = Bundle.main.object(forInfoDictionaryKey: "PondAppGroup") as? String ?? ""
        directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    }
    private struct State: Codable {
        var webSave: String?
        var widgetFeeds: [String: Int] = [:]
        var lastFeed: Date?
        var motionRevision = 0
        init() {}
        private enum CodingKeys: String, CodingKey { case webSave, widgetFeeds, lastFeed, motionRevision }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            webSave = try c.decodeIfPresent(String.self, forKey: .webSave)
            widgetFeeds = try c.decodeIfPresent([String: Int].self, forKey: .widgetFeeds) ?? [:]
            lastFeed = try c.decodeIfPresent(Date.self, forKey: .lastFeed)
            motionRevision = try c.decodeIfPresent(Int.self, forKey: .motionRevision) ?? 0
        }
    }
    enum StoreError: LocalizedError {
        case unavailable, missingPond
        var errorDescription: String? {
            switch self {
            case .unavailable: return PondL.text("池塘共享空间不可用，请检查 App Groups 签名配置。")
            case .missingPond: return PondL.text("请先打开LivingFish，创建池塘。")
            }
        }
    }
    static func dayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"; return f.string(from: date)
    }
    private func transaction<T>(_ body: (inout State) throws -> T) throws -> T {
        guard let directory else { throw StoreError.unavailable }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let fd = open(directory.appendingPathComponent("pond-widget.lock").path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard fd >= 0 else { throw StoreError.unavailable }
        defer { close(fd) }
        guard flock(fd, LOCK_EX) == 0 else { throw StoreError.unavailable }
        defer { flock(fd, LOCK_UN) }
        let url = directory.appendingPathComponent("pond-widget.json")
        var state: State
        if FileManager.default.fileExists(atPath: url.path) {
            state = try JSONDecoder().decode(State.self, from: Data(contentsOf: url))
        } else { state = State() }
        let old = try JSONEncoder().encode(state)
        let result = try body(&state)
        let data = try JSONEncoder().encode(state)
        if old != data { try data.write(to: url, options: .atomic) }
        return result
    }
    private static func object(_ raw: String?) -> [String: Any] {
        guard let raw, let data = raw.data(using: .utf8),
              let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return value
    }
    private static func snapshot(_ state: State, date: Date) -> PondWidgetSnapshot {
        let raw = object(state.webSave), day = dayKey(date)
        let rows = raw["fish"] as? [[String: Any]] ?? []
        let fish = rows.prefix(90).enumerated().map { index, row in
            let kinds = ["koi", "goldfish", "guppy", "betta", "neon", "zebra", "angel", "discus", "molly", "platy", "clownfish", "swordtail", "tigerbarb", "harlequin", "corydoras", "pearlgourami", "ram", "rainbow", "bluetang", "yellowtang", "royalgramma", "cardinal", "rummynose", "blackskirt", "ember", "whitecloud", "cherrybarb", "denison", "dwarfgourami", "honeygourami", "oscar", "arowana", "bristlenose", "clownloach", "glasscat", "emperor", "copperband", "banggai", "mandarin", "chromis", "firefish"]
            let value = row["species"] as? String ?? "koi"
            let species = kinds.contains(value) ? value : "koi"
            let candidate = row["color"] as? String
            let color = candidate?.range(of: "^#[0-9a-fA-F]{6}$", options: .regularExpression) != nil ? candidate?.lowercased() : nil
            return WidgetFish(id: row["id"] as? String ?? "koi-\(index)", name: row["name"] as? String ?? "锦鲤",
                       palette: row["palette"] as? Int ?? 0, seed: row["seed"] as? Double ?? 0, size: min(6, max(0.2, row["size"] as? Double ?? 1)), species: species, color: color)
        }
        let daily = raw["daily"] as? [String: Any] ?? [:]
        let receipt = raw["widgetDaily"] as? [String: Any] ?? [:]
        let base = daily["date"] as? String == day ? max(0, daily["count"] as? Int ?? 0) : 0
        let acknowledged = receipt["date"] as? String == day ? max(0, receipt["count"] as? Int ?? 0) : 0
        let settings = raw["settings"] as? [String: Any] ?? [:]
        var result = PondWidgetSnapshot(fish: fish, feedCount: base + max(0, (state.widgetFeeds[day] ?? 0) - acknowledged),
            weather: settings["weather"] as? String ?? "sunny", night: settings["night"] as? Bool ?? false,
            lastFeed: state.lastFeed, hasPond: !fish.isEmpty, motionRevision: state.motionRevision)
        let backgrounds = ["lotus", "coral", "lagoon", "kelp", "stream", "amazon", "aquascape", "zen", "deep", "starlight", "dutch", "bonsai", "dragonstone", "mangrove", "cenote", "tidepool", "volcanic", "ruins", "sakura", "autumn", "pearl", "shipwreck", "crystal", "pottery", "seashell", "glassgarden", "reefroom", "foresttank", "neontank", "rocktank", "bamboo", "iris", "waterlily", "willow", "maplepond", "pebblepond", "fernpond", "lotusbud", "goldenpond", "moonpond", "springpond", "reedpond", "plumpond", "copperpond", "anemone", "seagrass", "bluecoral", "pinkreef", "seacave", "atoll", "lavareef", "sponge", "fanreef", "ambersea", "arcticsea", "paludarium", "pagodatank", "redplanttank", "rivertank", "terracetank"]
        if let id = settings["background"] as? String, backgrounds.contains(id) { result.background = id }
        return result
    }
    func snapshot(date: Date = Date()) throws -> PondWidgetSnapshot {
        try transaction { Self.snapshot($0, date: date) }
    }
    func backup() throws -> String? { try transaction { $0.webSave } }
    func widgetFeedCount(date: Date = Date()) throws -> Int { try transaction { $0.widgetFeeds[Self.dayKey(date)] ?? 0 } }
    /// Returns whether displayed values changed; avoids unnecessary WidgetKit refreshes for fish simulation saves.
    @discardableResult func saveWeb(_ raw: String, date: Date = Date()) throws -> Bool {
        guard !Self.object(raw).isEmpty else { return false }
        return try transaction { state in
            let before = Self.snapshot(state, date: date)
            state.webSave = raw
            let after = Self.snapshot(state, date: date)
            let changed = before.feedCount != after.feedCount || before.fish != after.fish
                || before.night != after.night || before.weather != after.weather || before.background != after.background
            if changed { state.motionRevision &+= 1 }
            return changed
        }
    }
    @discardableResult func feed(date: Date = Date()) throws -> PondWidgetSnapshot {
        try transaction { state in
            guard Self.snapshot(state, date: date).hasPond else { throw StoreError.missingPond }
            let day = Self.dayKey(date)
            state.widgetFeeds[day] = min(999_999, (state.widgetFeeds[day] ?? 0) + 1)
            // Retain a week of counters to bound disk usage, including across time zone changes.
            let cutoff = Self.dayKey(date.addingTimeInterval(-7 * 86400))
            state.widgetFeeds = state.widgetFeeds.filter { $0.key >= cutoff }
            state.lastFeed = date
            state.motionRevision &+= 1
            return Self.snapshot(state, date: date)
        }
    }
    /// A non-feeding interaction: change the swim pose without modifying meal records.
    @discardableResult func stir(date: Date = Date()) throws -> PondWidgetSnapshot {
        try transaction { state in
            guard Self.snapshot(state, date: date).hasPond else { throw StoreError.missingPond }
            state.motionRevision &+= 1
            return Self.snapshot(state, date: date)
        }
    }
}

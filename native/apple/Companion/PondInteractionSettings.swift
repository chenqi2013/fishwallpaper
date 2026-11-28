import Foundation

/// Preferences shared by the phone's web scene and the native Watch scene.
struct PondInteractionSettings: Codable, Equatable {
    var feedOn = true
    var speed = 1.0
    var night = false
    var background = "crystal"
    static let backgrounds = ["lotus", "coral", "lagoon", "kelp", "stream", "amazon", "aquascape", "zen", "deep", "starlight", "dutch", "bonsai", "dragonstone", "mangrove", "cenote", "tidepool", "volcanic", "ruins", "sakura", "autumn", "pearl", "shipwreck", "crystal", "pottery", "seashell", "glassgarden", "reefroom", "foresttank", "neontank", "rocktank", "bamboo", "iris", "waterlily", "willow", "maplepond", "pebblepond", "fernpond", "lotusbud", "goldenpond", "moonpond", "springpond", "reedpond", "plumpond", "copperpond", "anemone", "seagrass", "bluecoral", "pinkreef", "seacave", "atoll", "lavareef", "sponge", "fanreef", "ambersea", "arcticsea", "paludarium", "pagodatank", "redplanttank", "rivertank", "terracetank"]

    init() {}
    init?(webSave: String) {
        guard let data = webSave.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let values = root["settings"] as? [String: Any] else { return nil }
        feedOn = values["feedOn"] as? Bool ?? true
        night = values["night"] as? Bool ?? false
        if let value = values["speed"] as? Double, value.isFinite { speed = min(2, max(0.3, value)) }
        if let value = values["background"] as? String, Self.backgrounds.contains(value) { background = value }
    }
    var isValid: Bool { speed.isFinite && (0.3...2).contains(speed) && Self.backgrounds.contains(background) }
}

struct PondSettingsUpdate: Codable, Equatable {
    let revision: Double
    let settings: PondInteractionSettings
    var isValid: Bool { revision.isFinite && revision > 0 && settings.isValid }
}

/// A newer immediate message must not be overwritten by a delayed application context.
final class PondSettingsCache {
    private let defaults: UserDefaults
    private let key = "pondCompanionSettings.v1"
    private(set) var latest: PondSettingsUpdate?
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key), let update = try? JSONDecoder().decode(PondSettingsUpdate.self, from: data), update.isValid {
            latest = update
        }
    }
    @discardableResult func accept(_ update: PondSettingsUpdate) -> Bool {
        guard update.isValid, update.revision > (latest?.revision ?? 0),
              let data = try? JSONEncoder().encode(update) else { return false }
        defaults.set(data, forKey: key); latest = update
        return true
    }
    @discardableResult func publish(_ settings: PondInteractionSettings, now: Double = Date().timeIntervalSince1970) -> Bool {
        guard latest?.settings != settings else { return false }
        return accept(.init(revision: max(now, (latest?.revision ?? 0) + 0.001), settings: settings))
    }
}

import Foundation

enum MacPondPreferences {
    static let bundleIdentifier = "com.anyukang.fishpet"
    static let legacyBundleIdentifier = "com.bichi.koipond"

    // The native backup contains the full aquarium, so WebKit can restore it
    // without moving or modifying the old application's data directory.
    static func migrate(legacy: [String: Any], into destination: UserDefaults) {
        if destination.object(forKey: "pondBackup") == nil,
           let raw = legacy["pondBackup"] as? String,
           let data = raw.data(using: .utf8),
           let save = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           save["settings"] is [String: Any], save["fish"] is [Any] {
            destination.set(raw, forKey: "pondBackup")
        }
        for key in ["desktopEnabled", "wallpaperPaused"] where destination.object(forKey: key) == nil {
            if let value = legacy[key] as? Bool { destination.set(value, forKey: key) }
        }
    }
}

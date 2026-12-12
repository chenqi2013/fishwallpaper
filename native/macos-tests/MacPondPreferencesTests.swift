import Foundation

@main
struct MacPondPreferencesTests {
    static func main() throws {
        let domain = "LivingFish.MigrationTests.\(UUID().uuidString)"
        let destination = UserDefaults(suiteName: domain)!
        defer { destination.removePersistentDomain(forName: domain) }
        let backup = ##"{"settings":{"background":"willow","soundOn":true},"fish":[{"species":"koi","size":45,"color":"#457bdd"}],"daily":{"fed":3}}"##
        let legacy: [String: Any] = ["pondBackup": backup, "desktopEnabled": true,
            "wallpaperPaused": false, "unrelated": "leave behind"]
        MacPondPreferences.migrate(legacy: legacy, into: destination)
        precondition(destination.string(forKey: "pondBackup") == backup)
        precondition(destination.bool(forKey: "desktopEnabled"))
        precondition(destination.object(forKey: "wallpaperPaused") != nil && !destination.bool(forKey: "wallpaperPaused"))
        precondition(destination.object(forKey: "unrelated") == nil)
        destination.set(false, forKey: "desktopEnabled")
        destination.set(true, forKey: "wallpaperPaused")
        destination.set("new aquarium", forKey: "pondBackup")
        MacPondPreferences.migrate(legacy: legacy, into: destination)
        precondition(destination.string(forKey: "pondBackup") == "new aquarium")
        precondition(!destination.bool(forKey: "desktopEnabled") && destination.bool(forKey: "wallpaperPaused"))
        destination.removePersistentDomain(forName: domain)
        for invalid in ["broken JSON", #"{"settings":{},"fish":"broken"}"#] {
            MacPondPreferences.migrate(legacy: ["pondBackup": invalid], into: destination)
            precondition(destination.object(forKey: "pondBackup") == nil)
        }
        MacPondPreferences.migrate(legacy: [:], into: destination)
        precondition(destination.object(forKey: "pondBackup") == nil)
        print("PASS: complete aquarium migration, existing settings preserved, invalid or missing backups ignored")
    }
}

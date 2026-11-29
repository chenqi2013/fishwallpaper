import Foundation
import CoreText

/// Bundled Watch texture frames encode 16 interleaved timer lanes.
/// Font resources stay in the signed extension bundle, where the widget renderer can load them.
struct PondWidgetAnimation {
    let referenceDate: Date
    static let shutter = "PondWatchShutter"
    private static let lock = NSLock()
    private static var registered: Set<String> = []
    private static let catalog: [String: String] = {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json", subdirectory: "WidgetAnimation"),
              let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return object["species"] as? [String: String] ?? [:]
    }()

    static func prepare(pond: PondWidgetSnapshot, compact: Bool, date: Date) -> Self {
        .init(referenceDate: Date(timeIntervalSince1970: floor(date.timeIntervalSince1970 / 60) * 60 - 60))
    }
    static func fontName(fish: WidgetFish, compact: Bool) -> String {
        let kind = fish.species == "koi" ? "koi\(max(0, min(6, fish.palette)))" : fish.species
        return "PondWatch4_\(compact ? "s" : "m")_\(kind)"
    }
    static func color(fish: WidgetFish) -> String {
        if let custom = fish.color { return custom }
        if fish.species == "koi" {
            return ["#cc331f", "#d52d29", "#d9a133", "#242424", "#d52d29", "#292929", "#cc291a"][max(0, min(6, fish.palette))]
        }
        return catalog[fish.species] ?? "#e37923"
    }
    static func phase(index: Int, seed: Double, count: Int = 6) -> Double {
        let seed = seed.isFinite ? seed : 0
        let seconds = Double(index) * PondWidgetMotion.duration / Double(max(1, count)) + seed.truncatingRemainder(dividingBy: 17) * 0.01
        return (seconds * 8).rounded() / 8
    }
    @discardableResult static func register(_ name: String, resources: URL? = nil) -> Bool {
        lock.lock(); defer { lock.unlock() }
        if registered.contains(name) { return true }
        if CTFontCopyPostScriptName(CTFontCreateWithName(name as CFString, 12, nil)) as String == name {
            registered.insert(name); return true
        }
        guard let root = resources ?? Bundle.main.url(forResource: "WidgetAnimation", withExtension: nil) else { return false }
        var error: Unmanaged<CFError>?
        let success = CTFontManagerRegisterFontsForURL(root.appendingPathComponent(name + ".ttf") as CFURL, .process, &error)
        let failure = error?.takeRetainedValue()
        if !success && CTFontCopyPostScriptName(CTFontCreateWithName(name as CFString, 12, nil)) as String != name {
            NSLog("Pond widget bundled font unavailable: %@", failure?.localizedDescription ?? name)
            return false
        }
        registered.insert(name); return true
    }
    static func font(name: String, lane: Int, size: CGFloat) -> CTFont {
        let face = name == shutter ? name : "\(name)_\(lane)"
        register(face)
        return CTFontCreateWithName(face as CFString, size, nil)
    }
}

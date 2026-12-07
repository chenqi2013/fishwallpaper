import AppKit
import ScreenSaver
import SpriteKit
import UniformTypeIdentifiers

/// Runs in the system's screen-saver host, independently of LivingFish and WebKit.
@objc(LivingFishScreenSaver)
final class LivingFishScreenSaver: ScreenSaverView {
    private var renderer: SKView!
    private var scene: WatchPondScene!
    private var options: NSPanel?
    private let preferences = ScreenSaverDefaults(forModuleWithName: "com.bichi.koipond.screensaver")!
    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        animationTimeInterval = 1.0 / 30
        renderer = SKView(frame: bounds)
        renderer.autoresizingMask = [.width, .height]; renderer.preferredFramesPerSecond = 30
        renderer.ignoresSiblingOrder = true
        scene = WatchPondScene(size: frame.size, resources: Bundle(for: LivingFishScreenSaver.self))
        scene.pond.scaleReference = 400
        scene.reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        loadSchool()
        renderer.presentScene(scene); addSubview(renderer)
    }
    required init?(coder: NSCoder) { nil }
    @discardableResult private func loadSchool() -> Bool {
        scene.resetFishNodes()
        let hasImport = preferences.string(forKey: "pondSave") != nil
        if let raw = preferences.string(forKey: "pondSave"), let settings = PondInteractionSettings(webSave: raw),
           let data = raw.data(using: .utf8), let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let fish = root["fish"] as? [[String: Any]] {
            let records = fish.enumerated().compactMap { index, row -> WatchFishRecord? in
                guard let id = row["species"] as? String, let info = scene.speciesCatalog.first(where: { $0.id == id }),
                      let size = row["size"] as? Double, size.isFinite else { return nil }
                let relative = min(5, max(0.5, size / info.size))
                let palette = min(7, max(0, row["palette"] as? Int ?? 0))
                let color = row["color"] as? String
                guard WatchFishColor.valid(color) else { return nil }
                return WatchFishRecord(style: index * 8 + palette, species: id, size: relative * info.watchSize, color: color)
            }
            if records.count == fish.count, records.count <= 90,
               (try? scene.pond.restoreSchool(records, catalog: scene.speciesCatalog)) != nil {
                scene.configure(settings); scene.synchronizeNodes(); return true
            }
        }
        let plans = scene.speciesCatalog.enumerated().map { index, info in
            WatchFishPlan(id: info.id, count: index < 6 ? 1 : 0, size: 1, color: nil, resize: true, recolor: true)
        }
        try? scene.pond.applySchool(plans, catalog: scene.speciesCatalog)
        scene.synchronizeNodes()
        return !hasImport
    }
    override func startAnimation() { super.startAnimation(); scene?.pond.resetClock(); renderer?.isPaused = false }
    override func stopAnimation() { renderer?.isPaused = true; super.stopAnimation() }
    override func animateOneFrame() {}
    override var hasConfigureSheet: Bool { true }
    override var configureSheet: NSWindow? {
        if let options { return options }
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 450, height: 210), styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = "LivingFish"
        let title = NSTextField(labelWithString: PondL.text("鱼群动态屏保"))
        title.font = .boldSystemFont(ofSize: 18); title.frame = NSRect(x: 24, y: 155, width: 400, height: 28)
        let note = NSTextField(wrappingLabelWithString: PondL.text("在 LivingFish 中导出屏保配置，再在这里导入，即可使用相同的鱼群、颜色和背景。"))
        note.frame = NSRect(x: 24, y: 82, width: 400, height: 62)
        let load = NSButton(title: PondL.text("导入鱼群配置…"), target: self, action: #selector(importSettings))
        load.bezelStyle = .rounded; load.frame = NSRect(x: 20, y: 22, width: 210, height: 32)
        let done = NSButton(title: PondL.text("好"), target: self, action: #selector(closeOptions))
        done.bezelStyle = .rounded; done.keyEquivalent = "\r"; done.frame = NSRect(x: 340, y: 22, width: 85, height: 32)
        for view in [title, note, load, done] { panel.contentView?.addSubview(view) }
        options = panel; return panel
    }
    @objc private func importSettings() {
        let picker = NSOpenPanel(); picker.allowedContentTypes = [.json]; picker.allowsMultipleSelection = false
        guard picker.runModal() == .OK, let url = picker.url else { return }
        do {
            guard (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) <= 2_000_000 else { throw CocoaError(.fileReadTooLarge) }
            let data = try Data(contentsOf: url)
            guard let raw = String(data: data, encoding: .utf8), PondInteractionSettings(webSave: raw) != nil,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any], let fish = root["fish"] as? [[String: Any]], fish.count <= 90 else { throw CocoaError(.fileReadCorruptFile) }
            let previous = preferences.object(forKey: "pondSave")
            preferences.set(raw, forKey: "pondSave")
            guard loadSchool() else {
                preferences.set(previous, forKey: "pondSave"); loadSchool(); throw CocoaError(.fileReadCorruptFile)
            }
            preferences.synchronize()
        } catch {
            let alert = NSAlert(); alert.messageText = PondL.text("操作未完成"); alert.informativeText = error.localizedDescription; alert.runModal()
        }
    }
    @objc private func closeOptions() { if let options { options.sheetParent?.endSheet(options); options.orderOut(nil) } }
    // Test host reads state without changing the user's selected screen saver or locking the computer.
    @objc func diagnosticsJSON() -> NSString {
        let value: [String: Any] = ["ready": scene.assetsReady, "fish": scene.pond.fish.count,
            "time": scene.pond.time, "frames": scene.renderedFrames, "fps": scene.measuredFPS]
        return String(data: try! JSONSerialization.data(withJSONObject: value), encoding: .utf8)! as NSString
    }
}

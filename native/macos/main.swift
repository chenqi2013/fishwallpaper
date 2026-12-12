// LivingFish: native controls and a public-API desktop layer below Finder icons.
import AppKit
import SwiftUI
import ServiceManagement
import WebKit
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate, ObservableObject {
    @Published private(set) var desktopEnabled = false
    @Published private(set) var userPaused = false
    @Published private(set) var loginEnabled = false
    @Published private(set) var settingWallpaper = false
    @Published var desktopMessage: String?
    @Published var operationError: String?
    var interactiveWindow: NSWindow?
    var interactive: MacPondController?
    var wallpapers: [(NSWindow, MacPondController)] = []
    private var statusItem: NSStatusItem?
    private var observers: [NSObjectProtocol] = []
    private var screenAsleep = false
    private var terminating = false
    private var terminationReplied = false
    let desktopInteraction = DesktopInteraction()
    let testFolder = ProcessInfo.processInfo.environment["BICHI_SELFTEST"]
    lazy var dataStore: WKWebsiteDataStore = testFolder == nil ? .default() : .nonPersistent()
    lazy var preferences: UserDefaults = testFolder == nil ? .standard : UserDefaults(suiteName: "LivingFish.SelfTest.\(ProcessInfo.processInfo.processIdentifier)")!
    private(set) var lastSave: String?
    var controllers: [MacPondController] { wallpapers.map { $0.1 } + (interactive.map { [$0] } ?? []) }
    static let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if !LIVINGFISH_APP_STORE
        if testFolder == nil, Bundle.main.bundleIdentifier == MacPondPreferences.bundleIdentifier {
            let legacy = preferences.persistentDomain(forName: MacPondPreferences.legacyBundleIdentifier) ?? [:]
            MacPondPreferences.migrate(legacy: legacy, into: preferences)
        }
        #endif
        lastSave = preferences.string(forKey: "pondBackup")
        desktopEnabled = preferences.bool(forKey: "desktopEnabled")
        userPaused = preferences.bool(forKey: "wallpaperPaused")
        loginEnabled = SMAppService.mainApp.status == .enabled
        buildMenus()
        desktopInteraction.enabled = { [weak self] in
            guard let self else { return false }
            return self.desktopEnabled && !self.userPaused && !self.screenAsleep
        }
        desktopInteraction.tap = { [weak self] point in self?.feedDesktop(at: point) }
        desktopInteraction.start()
        if desktopEnabled { rebuildWallpaper() }
        openInteractive()
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.rebuildWallpaper() } })
        let center = NSWorkspace.shared.notificationCenter
        for (name, asleep) in [(NSWorkspace.screensDidSleepNotification, true), (NSWorkspace.screensDidWakeNotification, false),
                                (NSWorkspace.sessionDidResignActiveNotification, true), (NSWorkspace.sessionDidBecomeActiveNotification, false)] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.screenAsleep = asleep; self?.applyPlayback() }
            })
        }
        if let folder = testFolder { runSelfTest(folder: folder) }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { openInteractive(); return true }

    @objc func openInteractive() {
        NSApp.setActivationPolicy(.regular)
        if let window = interactiveWindow {
            window.deminiaturize(nil); window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true); applyPlayback(); return
        }
        let controller = MacPondController(owner: self, wallpaper: false)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1180, height: 740),
            styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false; window.title = "LivingFish"
        window.minSize = NSSize(width: 760, height: 520)
        window.backgroundColor = NSColor(red: 0.045, green: 0.095, blue: 0.16, alpha: 1)
        window.appearance = NSAppearance(named: .darkAqua)
        window.delegate = self
        window.contentView = NSHostingView(rootView: MacPondScreen(controller: controller, host: self, model: controller.model))
        window.center(); interactive = controller; interactiveWindow = window
        window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); applyPlayback()
    }
    func setDesktopEnabled(_ enabled: Bool) {
        guard desktopEnabled != enabled else { return }
        desktopEnabled = enabled; preferences.set(enabled, forKey: "desktopEnabled"); rebuildWallpaper()
    }
    private func rebuildWallpaper() {
        for (window, controller) in wallpapers { controller.dispose(); window.close() }
        wallpapers.removeAll()
        if desktopEnabled {
            for screen in NSScreen.screens {
                let controller = MacPondController(owner: self, wallpaper: true)
                let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false; window.level = Self.desktopLevel
                window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
                window.isOpaque = true; window.hasShadow = false
                window.backgroundColor = .black; window.ignoresMouseEvents = true
                window.title = "LivingFish Desktop"; window.contentView = controller.web
                window.orderFrontRegardless(); wallpapers.append((window, controller))
            }
        }
        applyPlayback()
    }
    func setPaused(_ paused: Bool) {
        userPaused = paused; preferences.set(paused, forKey: "wallpaperPaused"); applyPlayback()
    }
    func feedDesktop(at point: CGPoint) {
        guard desktopEnabled, !userPaused, !screenAsleep else { return }
        // Quartz uses top-left screen coordinates; WebKit's viewport is in logical CSS points.
        let mainHeight = NSScreen.screens.first?.frame.height ?? 0
        let cocoa = CGPoint(x: point.x, y: mainHeight - point.y)
        guard let pair = wallpapers.first(where: { $0.0.frame.contains(cocoa) }), pair.1.ready else { return }
        let frame = pair.0.frame
        pair.1.web.callAsyncJavaScript("window.pondDesktopTap?.(u*innerWidth,v*innerHeight)",
            arguments: ["u": (cocoa.x-frame.minX)/frame.width, "v": (frame.maxY-cocoa.y)/frame.height],
            in: nil, in: .page, completionHandler: nil)
    }
    func applyPlayback() {
        let foreground = interactiveWindow?.isVisible == true && interactiveWindow?.isMiniaturized == false
        let audioOwner = foreground ? interactive : (userPaused ? nil : wallpapers.first?.1)
        for controller in controllers where controller.ready {
            let paused = screenAsleep || (controller.isWallpaper ? userPaused : !foreground)
            controller.web.callAsyncJavaScript("window.__macAudioOwner=audio;window.pondControl?.pause(paused);window.__macUpdateAudio?.()",
                arguments: ["paused": paused, "audio": controller === audioOwner], in: nil, in: .page, completionHandler: nil)
        }
    }
    func receiveSave(_ raw: String, from sender: WKWebView?) {
        guard let data = raw.data(using: .utf8), let save = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              save["settings"] is [String: Any], save["fish"] is [Any] else { return }
        let previous = lastSave.flatMap { $0.data(using: .utf8) }.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        if (save["rev"] as? Double ?? 0) >= (previous?["rev"] as? Double ?? 0) {
            lastSave = raw; preferences.set(raw, forKey: "pondBackup")
        }
        for controller in controllers where controller.web !== sender && controller.ready {
            controller.web.callAsyncJavaScript("window.__pondSync?.(raw);window.__macUpdateAudio?.()",
                arguments: ["raw": raw], in: nil, in: .page, completionHandler: nil)
        }
    }
    func setLogin(_ enabled: Bool) {
        guard testFolder == nil else { return }
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginEnabled = SMAppService.mainApp.status == .enabled
            if enabled && !loginEnabled { SMAppService.openSystemSettingsLoginItems() }
        } catch { operationError = PondL.text("无法更改登录项") + "\n" + error.localizedDescription }
    }
    func installScreenSaver() {
        guard let saver = Bundle.main.url(forResource: "LivingFish", withExtension: "saver") else {
            operationError = PondL.text("缺少屏保资源，请重新安装 LivingFish。"); return
        }
        if !NSWorkspace.shared.open(saver) { operationError = PondL.text("无法打开屏保安装程序，请稍后重试。") }
    }
    func exportScreenSaverSettings() {
        interactive?.model.flushSettings()
        guard let source = interactive, source.ready else { operationError = PondL.text("池塘尚未就绪，请稍后重试"); return }
        source.web.callAsyncJavaScript("await window.pondNative.request('snapshot');persist();return localStorage.getItem('bichi-pond-v1')",
            arguments: [:], in: nil, in: .page) { [weak self] result in
            guard let self else { return }
            do {
                guard let raw = try result.get() as? String else { throw PondNativeError.invalidResponse }
                let panel = NSSavePanel(); panel.allowedContentTypes = [.json]
                panel.nameFieldStringValue = "LivingFish-ScreenSaver.json"
                guard panel.runModal() == .OK, let url = panel.url else { return }
                try Data(raw.utf8).write(to: url, options: .atomic)
            } catch { self.operationError = error.localizedDescription }
        }
    }
    func setStaticWallpaper() {
        guard !settingWallpaper else { return }
        openInteractive(); interactive?.model.flushSettings()
        guard let source = interactive, source.ready else { operationError = PondL.text("池塘尚未就绪，请稍后重试"); return }
        settingWallpaper = true; desktopMessage = nil
        // A snapshot request queues behind pending settings/background changes in the shared bridge.
        source.nativeRequest("snapshot") { [weak self, weak source] result in
            guard let self, let source else { return }
            if case .failure(let error) = result { self.settingWallpaper = false; self.operationError = error.localizedDescription; return }
            source.web.takeSnapshot(with: nil) { [weak self] image, error in
                guard let self else { return }
                defer { self.settingWallpaper = false }
                do {
                    if let error { throw error }
                    guard let image else { throw PondNativeError.invalidResponse }
                    let file = try self.saveWallpaperImage(image)
                    let workspace = NSWorkspace.shared
                    var changed: [(NSScreen, URL, [NSWorkspace.DesktopImageOptionKey: Any])] = []
                    do {
                        for screen in NSScreen.screens {
                            let old = workspace.desktopImageURL(for: screen), options = workspace.desktopImageOptions(for: screen) ?? [:]
                            try workspace.setDesktopImageURL(file, for: screen, options: [
                                .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
                                .allowClipping: true, .fillColor: NSColor.black])
                            if let old { changed.append((screen, old, options)) }
                        }
                    } catch {
                        for (screen, file, options) in changed { try? workspace.setDesktopImageURL(file, for: screen, options: options) }
                        throw error
                    }
                    self.setDesktopEnabled(false)
                    self.desktopMessage = PondL.text("已将当前画面设为桌面壁纸，退出应用后仍会保留。")
                } catch { self.operationError = error.localizedDescription }
            }
        }
    }
    func saveWallpaperImage(_ image: NSImage) throws -> URL {
        guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else { throw PondNativeError.invalidResponse }
        let directory: URL
        if let testFolder { directory = URL(fileURLWithPath: testFolder) }
        else {
            directory = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                appropriateFor: nil, create: true).appendingPathComponent("LivingFish/Wallpapers", isDirectory: true)
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appendingPathComponent("LivingFish-\(UUID().uuidString).png")
        try png.write(to: file, options: .atomic); return file
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        // Hiding retains an unsaved fish draft; opening the app returns to the same panel.
        interactive?.model.flushSettings(); sender.orderOut(nil)
        NSApp.setActivationPolicy(.accessory); applyPlayback(); return false
    }
    func windowDidMiniaturize(_ notification: Notification) { applyPlayback() }
    func windowDidDeminiaturize(_ notification: Notification) { applyPlayback() }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        desktopInteraction.stop()
        if testFolder != nil { return .terminateNow }
        guard !terminating else { return .terminateNow }
        terminating = true; interactive?.model.flushSettings()
        let group = DispatchGroup()
        for controller in controllers where controller.ready {
            group.enter()
            controller.nativeRequest("snapshot") { _ in
                controller.web.evaluateJavaScript("persist()") { _, _ in group.leave() }
            }
        }
        group.notify(queue: .main) { [weak self] in self?.finishTermination() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.finishTermination() }
        return .terminateLater
    }
    private func finishTermination() {
        guard !terminationReplied else { return }
        terminationReplied = true; NSApp.reply(toApplicationShouldTerminate: true)
    }
    private func buildMenus() {
        let main = NSMenu(), appItem = NSMenuItem(), appMenu = NSMenu()
        appMenu.addItem(item(PondL.text("打开交互窗口"), #selector(openInteractive), "i"))
        appMenu.addItem(item(PondL.text("设置") + "…", #selector(openSettings), ",")); appMenu.addItem(.separator())
        appMenu.addItem(item(PondL.text("退出 LivingFish"), #selector(quitApp), "q")); appItem.submenu = appMenu; main.addItem(appItem)
        let editItem = NSMenuItem(), edit = NSMenu(title: PondL.text("编辑"))
        for (key, action, shortcut) in [("撤销", "undo:", "z"), ("重做", "redo:", "Z"), ("剪切", "cut:", "x"),
                                         ("拷贝", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a")] {
            edit.addItem(withTitle: PondL.text(key), action: Selector(action), keyEquivalent: shortcut)
        }
        editItem.submenu = edit; main.addItem(editItem)
        let windowItem = NSMenuItem(), windowMenu = NSMenu(title: PondL.text("窗口"))
        windowMenu.addItem(withTitle: PondL.text("最小化"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: PondL.text("关闭"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = windowMenu; main.addItem(windowItem); NSApp.mainMenu = main; NSApp.windowsMenu = windowMenu
        let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "fish", accessibilityDescription: "LivingFish"); status.button?.toolTip = "LivingFish"
        let menu = NSMenu(); menu.delegate = self
        menu.addItem(item(PondL.text("打开交互窗口"), #selector(openInteractive), "i"))
        menu.addItem(item(PondL.text("我的鱼群"), #selector(openFish), ""))
        menu.addItem(item(PondL.text("设置"), #selector(openSettings), ",")); menu.addItem(.separator())
        let desktop = item(PondL.text("启用动态桌面"), #selector(toggleDesktop), ""); desktop.tag = 101; menu.addItem(desktop)
        let pause = item(PondL.text("暂停壁纸动画"), #selector(togglePause), "p"); pause.tag = 102; menu.addItem(pause)
        menu.addItem(item(PondL.text("将当前画面设为桌面壁纸"), #selector(staticWallpaper), ""))
        let login = item(PondL.text("登录时启动"), #selector(toggleLogin), ""); login.tag = 103; menu.addItem(login)
        menu.addItem(.separator()); menu.addItem(item(PondL.text("退出 LivingFish"), #selector(quitApp), "q"))
        status.menu = menu; statusItem = status
    }
    private func item(_ title: String, _ action: Selector, _ key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key); item.target = self; return item
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        loginEnabled = SMAppService.mainApp.status == .enabled
        for item in menu.items {
            if item.tag == 101 { item.state = desktopEnabled ? .on : .off }
            if item.tag == 102 { item.state = userPaused ? .on : .off; item.isEnabled = desktopEnabled }
            if item.tag == 103 { item.state = loginEnabled ? .on : .off }
        }
    }
    private func showPanel(_ panel: PondNativePanel) { openInteractive(); NotificationCenter.default.post(name: .macPondPanel, object: panel) }
    @objc private func openFish() { showPanel(.fish) }
    @objc private func openSettings() { showPanel(.settings) }
    @objc private func toggleDesktop() { setDesktopEnabled(!desktopEnabled) }
    @objc private func togglePause() { setPaused(!userPaused) }
    @objc private func toggleLogin() { setLogin(!loginEnabled) }
    @objc private func staticWallpaper() { setStaticWallpaper() }
    @objc private func quitApp() { NSApp.terminate(nil) }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}

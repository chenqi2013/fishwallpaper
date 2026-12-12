import AppKit
import SwiftUI
import WebKit

final class WeakSaveHandler: NSObject, WKScriptMessageHandler {
    weak var owner: AppDelegate?
    init(_ owner: AppDelegate) { self.owner = owner }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let raw = message.body as? String, raw.utf8.count < 2_000_000 else { return }
        MainActor.assumeIsolated { owner?.receiveSave(raw, from: message.webView) }
    }
}

@MainActor
final class MacPondController: NSObject, PondNativeRequesting, WKNavigationDelegate {
    let web: WKWebView
    let model = PondNativeModel()
    let isWallpaper: Bool
    weak var owner: AppDelegate?
    private(set) var ready = false
    init(owner: AppDelegate, wallpaper: Bool) {
        self.owner = owner; isWallpaper = wallpaper
        let config = WKWebViewConfiguration()
        config.websiteDataStore = owner.dataStore
        config.applicationNameForUserAgent = "LivingFish/1.3.0"
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(WeakSaveHandler(owner), name: "pond")
        var startup = "document.documentElement.classList.add('ios-app');window.POND_LANGUAGE='\(PondL.language)';"
        if wallpaper { startup += "document.documentElement.classList.add('mac-wallpaper');" }
        if let raw = owner.lastSave, let data = try? JSONSerialization.data(withJSONObject: [raw]),
           let literal = String(data: data, encoding: .utf8) {
            startup += "try{localStorage.setItem('bichi-pond-v1',\(literal)[0]);}catch{}"
        }
        config.userContentController.addUserScript(WKUserScript(source: startup, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.addUserScript(WKUserScript(source: PondNativeBridge.source,
            injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        // Desktop displays share one audio owner, to avoid echoes from identical water sounds.
        config.userContentController.addUserScript(WKUserScript(source: """
            window.__macAudioOwner=false;
            document.addEventListener('DOMContentLoaded',()=>{
              const style=document.createElement('style');style.textContent='.mac-wallpaper #toast{display:none!important}';document.head.appendChild(style);
              window.__macUpdateAudio=()=>{if(typeof sound!=='undefined'&&sound.context&&sound.active){
                if(window.__macAudioOwner&&!document.hidden&&!paused)sound.context.resume().catch(()=>{});
                else sound.context.suspend().catch(()=>{});
              }};
              document.addEventListener('visibilitychange',window.__macUpdateAudio);
              setInterval(window.__macUpdateAudio,750);
            },{once:true});
            """, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        web = WKWebView(frame: .zero, configuration: config)
        super.init(); model.controller = self
        web.navigationDelegate = self
        web.underPageBackgroundColor = NSColor(red: 0.045, green: 0.095, blue: 0.16, alpha: 1)
        guard let url = Bundle.main.url(forResource: "index", withExtension: "html") else {
            model.error = PondL.text("缺少池塘资源，请重新构建应用。"); return
        }
        web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }
    func nativeRequest(_ command: String, payload: [String: Any] = [:], completion: @escaping (Result<String, Error>) -> Void) {
        guard ready else { completion(.failure(PondNativeError.invalidResponse)); return }
        web.callAsyncJavaScript("return await window.pondNative.request(command,payload)",
            arguments: ["command": command, "payload": payload], in: nil, in: .page) { result in
            completion(result.flatMap { value in
                guard let raw = value as? String else { return .failure(PondNativeError.invalidResponse) }
                return .success(raw)
            })
        }
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        if let raw = owner?.lastSave {
            web.callAsyncJavaScript("window.__pondSync?.(raw)", arguments: ["raw": raw], in: nil, in: .page) { [weak self] _ in self?.model.reload() }
        } else { model.reload() }
        owner?.applyPlayback()
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { ready = false; webView.reload() }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { model.error = error.localizedDescription }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.cancel); return }
        if url.isFileURL { decisionHandler(.allow); return }
        decisionHandler(.cancel)
        if navigationAction.navigationType == .linkActivated, ["https", "http"].contains(url.scheme ?? "") { NSWorkspace.shared.open(url) }
    }
    func dispose() {
        web.stopLoading(); web.configuration.userContentController.removeScriptMessageHandler(forName: "pond")
        web.navigationDelegate = nil; web.loadHTMLString("", baseURL: nil)
    }
}

struct MacPondWebView: NSViewRepresentable {
    let web: WKWebView
    func makeNSView(context: Context) -> WKWebView { web }
    func updateNSView(_ view: WKWebView, context: Context) {}
}
struct MacDesktopSettings: View {
    @ObservedObject var host: AppDelegate
    var body: some View {
        Toggle(PondL.text("启用动态桌面"), isOn: Binding(get: { host.desktopEnabled }, set: host.setDesktopEnabled))
            .accessibilityIdentifier("pond.mac.desktop.enabled")
        Toggle(PondL.text("暂停壁纸动画"), isOn: Binding(get: { host.userPaused }, set: host.setPaused)).disabled(!host.desktopEnabled)
        Toggle(PondL.text("登录时启动"), isOn: Binding(get: { host.loginEnabled }, set: host.setLogin))
        Text(PondL.text("在空白桌面单击投喂，关闭投喂时点击逗鱼；双击鱼跃与 App 设置一致。"))
            .font(.caption).foregroundStyle(.secondary)
        #if !LIVINGFISH_APP_STORE
        Button { host.installScreenSaver() } label: { Label(PondL.text("安装鱼群动态屏保…"), systemImage: "moon.stars") }
        VStack(alignment: .leading, spacing: 6) {
            Label(PondL.text("屏保设置方法"), systemImage: "info.circle")
                .font(.callout.weight(.medium))
            Text(PondL.text("1. 安装后打开“系统设置 → 墙纸 → 屏幕保护程序…”。\n2. 将“使用屏幕保护程序”切换为“自定义”。\n3. 滚动到底部，在“其他 → 全部显示”中选择 LivingFish，再点“完成”。"))
                .font(.caption).foregroundStyle(.secondary)
            Text(PondL.text("如果系统设置中已有独立的“屏幕保护程序”页面，可直接进入该页面选择 LivingFish。"))
                .font(.caption).foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("pond.mac.screensaver.guide")
        Button { host.exportScreenSaverSettings() } label: { Label(PondL.text("导出屏保鱼群配置…"), systemImage: "square.and.arrow.up") }
        Text(PondL.text("安装后在系统设置中选择 LivingFish 屏保。锁屏空闲时由系统展示，鼠标或键盘会唤起解锁界面。"))
            .font(.caption).foregroundStyle(.secondary)
        #endif
        Button { host.setStaticWallpaper() } label: { Label(PondL.text("将当前画面设为桌面壁纸"), systemImage: "photo") }
            .disabled(host.settingWallpaper).accessibilityIdentifier("pond.mac.desktop.static")
        Text(PondL.text("动态桌面在应用运行时播放，退出后显示原来的系统壁纸。"))
            .font(.caption).foregroundStyle(.secondary)
        if let message = host.desktopMessage { Text(message).font(.caption).foregroundStyle(.cyan) }
    }
}
struct MacPondScreen: View {
    let controller: MacPondController
    @ObservedObject var host: AppDelegate
    @ObservedObject var model: PondNativeModel
    @State private var panel: PondNativePanel?
    var body: some View {
        ZStack(alignment: .topTrailing) {
            MacPondWebView(web: controller.web).frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityHidden(panel != nil)
            MacMoreButton(host: host) { panel = $0 }
                .frame(width: 48, height: 48)
                .accessibilityLabel(PondL.text("更多操作")).accessibilityIdentifier("pond.native.menu")
                .accessibilityHidden(panel != nil).padding(16)
        }
        .overlay {
            if let selected = panel {
                PondNativeDialog(model: model, panel: selected, close: { panel = nil }, extraSettings: AnyView(MacDesktopSettings(host: host)))
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: panel) { value in model.setPanelOpen(value != nil) }
        .animation(.easeOut(duration: 0.18), value: panel)
        .onReceive(NotificationCenter.default.publisher(for: .macPondPanel)) { notification in
            if let selected = notification.object as? PondNativePanel, !model.saving, panel == nil { panel = selected }
        }
        .alert(PondL.text("操作未完成"), isPresented: Binding(get: { host.operationError != nil }, set: { if !$0 { host.operationError = nil } })) {
            Button(PondL.text("好"), role: .cancel) { host.operationError = nil }
        } message: { Text(host.operationError ?? "") }
        .onDisappear { model.flushSettings() }
    }
}
// AppKit's Menu label collapses custom SwiftUI backgrounds. A real 48-point NSButton
// preserves the same centered circular hit target as iOS, with an ordinary native NSMenu.
@MainActor
struct MacMoreButton: NSViewRepresentable {
    @ObservedObject var host: AppDelegate
    let select: (PondNativePanel) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(image: NSImage(systemSymbolName: "ellipsis", accessibilityDescription: PondL.text("更多操作"))!,
            target: context.coordinator, action: #selector(Coordinator.open(_:)))
        button.isBordered = false
        button.image = button.image?.withSymbolConfiguration(.init(pointSize: 23, weight: .semibold))
        button.contentTintColor = .white; button.imagePosition = .imageOnly
        button.wantsLayer = true; button.layer?.cornerRadius = 24
        button.layer?.backgroundColor = NSColor(red: 0.08, green: 0.16, blue: 0.23, alpha: 0.78).cgColor
        button.layer?.borderWidth = 1; button.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        button.setAccessibilityLabel(PondL.text("更多操作")); button.setAccessibilityIdentifier("pond.native.menu")
        return button
    }
    func updateNSView(_ view: NSButton, context: Context) { context.coordinator.parent = self }
    @MainActor final class Coordinator: NSObject {
        var parent: MacMoreButton
        init(_ parent: MacMoreButton) { self.parent = parent }
        @objc func open(_ sender: NSButton) {
            let menu = NSMenu()
            let choices: [(String, String, Int)] = [("鱼群", "fish", 1), ("设置", "gearshape", 2),
                (parent.host.desktopEnabled ? "关闭动态桌面" : "启用动态桌面", "desktopcomputer", 3),
                ("将当前画面设为桌面壁纸", "photo", 4)]
            for (key, symbol, tag) in choices {
                if tag == 3 { menu.addItem(.separator()) }
                let item = NSMenuItem(title: PondL.text(key), action: #selector(pick(_:)), keyEquivalent: "")
                item.target = self; item.tag = tag
                item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
                if tag == 4 { item.isEnabled = !parent.host.settingWallpaper }
                menu.addItem(item)
            }
            menu.autoenablesItems = false
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: 0), in: sender)
        }
        @objc func pick(_ sender: NSMenuItem) {
            switch sender.tag {
            case 1: parent.select(.fish)
            case 2: parent.select(.settings)
            case 3: parent.host.setDesktopEnabled(!parent.host.desktopEnabled)
            case 4: parent.host.setStaticWallpaper()
            default: break
            }
        }
    }
}
extension Notification.Name { static let macPondPanel = Notification.Name("LivingFishNativePanel") }

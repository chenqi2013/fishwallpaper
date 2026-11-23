import SwiftUI
import WebKit
import WidgetKit

@main
struct PondApp: App {
    var body: some Scene { WindowGroup { content } }
    @ViewBuilder private var content: some View {
        #if DEBUG
        if ProcessInfo.processInfo.environment["BICHI_WIDGET_PREVIEW"] == "1" {
            WidgetPreviewScreen()
        } else { PondScreen() }
        #else
        PondScreen()
        #endif
    }
}

private struct PondScreen: View {
    @State private var fullscreen = false
    var body: some View {
        PondView(fullscreen: $fullscreen).ignoresSafeArea().statusBarHidden(true)
            .persistentSystemOverlays(fullscreen ? .hidden : .automatic)
    }
}

struct PondView: UIViewControllerRepresentable {
    @Binding var fullscreen: Bool
    func makeUIViewController(context: Context) -> PondController {
        let controller = PondController(), binding = $fullscreen
        controller.onFullscreen = { binding.wrappedValue = $0 }
        return controller
    }
    func updateUIViewController(_ controller: PondController, context: Context) {}
}

private final class SaveHandler: NSObject, WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        if let raw = message.body as? String, raw.utf8.count < 2_000_000 {
            UserDefaults.standard.set(raw, forKey: "pondBackup")
            do {
                if try PondWidgetStore().saveWeb(raw) {
                    WidgetCenter.shared.reloadTimelines(ofKind: PondWidgetStore.kind)
                }
            } catch { NSLog("Widget save failed: %@", error.localizedDescription) }
        }
    }
}

private final class PondUIHandler: NSObject, WKScriptMessageHandler {
    weak var controller: PondController?
    init(_ controller: PondController) { self.controller = controller }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let options = message.body as? [String: Any], let fullscreen = options["fullscreen"] as? Bool else { return }
        self.controller?.setFullscreen(fullscreen)
    }
}

final class PondController: UIViewController, WKNavigationDelegate {
    private var web: WKWebView!
    private let errorLabel = UILabel()
    private var fullscreen = false
    var onFullscreen: ((Bool) -> Void)?
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { fullscreen }
    func setFullscreen(_ value: Bool) {
        fullscreen = value
        onFullscreen?(value)
        setNeedsUpdateOfHomeIndicatorAutoHidden()
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.35, green: 0.48, blue: 0.4, alpha: 1)
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.ignoresViewportScaleLimits = false
        config.userContentController.add(SaveHandler(), name: "pond")
        config.userContentController.add(PondUIHandler(self), name: "pondUI")
        config.userContentController.addUserScript(WKUserScript(
            source: "document.documentElement.classList.add('ios-app');",
            injectionTime: .atDocumentStart, forMainFrameOnly: true))
        // Keep a native backup as well as WKWebView's persistent local storage.
        if let raw = UserDefaults.standard.string(forKey: "pondBackup") ?? (try? PondWidgetStore().backup()),
           let data = try? JSONSerialization.data(withJSONObject: [raw]),
           let array = String(data: data, encoding: .utf8) {
            config.userContentController.addUserScript(WKUserScript(source:
                "try { if (!localStorage.getItem('bichi-pond-v1')) localStorage.setItem('bichi-pond-v1',\(array)[0]); } catch {}",
                injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        web = WKWebView(frame: view.bounds, configuration: config)
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.isOpaque = false
        web.navigationDelegate = self
        #if DEBUG
        if #available(iOS 16.4, *) { web.isInspectable = true }
        #endif
        view.addSubview(web)
        errorLabel.frame = view.bounds.insetBy(dx: 28, dy: 80)
        errorLabel.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center
        errorLabel.textColor = .white
        errorLabel.isHidden = true
        view.addSubview(errorLabel)
        guard let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") else {
            showError("缺少池塘资源，请重新构建应用。"); return
        }
        web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        NotificationCenter.default.addObserver(self, selector: #selector(background), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(foreground), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    deinit { NotificationCenter.default.removeObserver(self) }
    @objc private func background() {
        web.evaluateJavaScript("persist(); window.pondControl?.pause(true)")
        #if DEBUG
        if ProcessInfo.processInfo.environment["BICHI_WIDGET_SWIM_TEST"] == "1", #available(iOS 17.0, *) {
            let task = UIApplication.shared.beginBackgroundTask(withName: "Widget swim verification", expirationHandler: nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 20) {
                Task { @MainActor in
                    _ = try? await StirPondIntent().perform()
                    UIApplication.shared.endBackgroundTask(task)
                }
            }
        }
        #endif
    }
    @objc private func foreground() {
        web.evaluateJavaScript("window.pondControl?.pause(false)")
        syncWidgetFeeds()
    }
    private func syncWidgetFeeds() {
        do {
            let entry: [String: Any] = ["date": PondWidgetStore.dayKey(), "count": try PondWidgetStore().widgetFeedCount()]
            let data = try JSONSerialization.data(withJSONObject: entry)
            let json = String(decoding: data, as: UTF8.self)
            web.evaluateJavaScript("if(window.__pondWidgetSync){window.__pondWidgetSync(\(json));persist();}")
        } catch { NSLog("Widget feed sync failed: %@", error.localizedDescription) }
    }
    private func showError(_ message: String) { errorLabel.text = message; errorLabel.isHidden = false }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { showError(error.localizedDescription) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.cancel); return }
        if url.isFileURL { decisionHandler(.allow) }
        else {
            decisionHandler(.cancel)
            if navigationAction.navigationType == .linkActivated, ["https", "http"].contains(url.scheme ?? "") { UIApplication.shared.open(url) }
        }
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        errorLabel.isHidden = true
        syncWidgetFeeds()
        #if DEBUG
        if ProcessInfo.processInfo.environment["BICHI_FISH_SELFTEST"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.runFishSmoke() }
        }
        if ProcessInfo.processInfo.environment["BICHI_FISH_REOPEN"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in self?.runFishReopen() }
        }
        if ProcessInfo.processInfo.environment["BICHI_BACKDROP_SELFTEST"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.runBackdropSmoke() }
        }
        if ProcessInfo.processInfo.environment["BICHI_WIDGET_SELFTEST"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.runWidgetSmoke() }
        }
        if ProcessInfo.processInfo.environment["BICHI_SELFTEST"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in self?.runMenuSmoke() }
        }
        #endif
    }
    #if DEBUG
    private func runMenuSmoke() {
        web.callAsyncJavaScript("""
        for(let i=0;i<60&&!renderer;i++)await new Promise(r=>setTimeout(r,200));
        const checks={},menu=document.querySelector('#app-menu'),summary=menu.querySelector('summary');
        const actions=[...menu.querySelectorAll('[data-app-action]')].map(b=>b.dataset.appAction);
        checks.twoItems=actions.join(',')==='fish,settings';
        checks.iconOnly=summary.textContent.trim()===''&&!!summary.querySelector('svg')&&!!summary.getAttribute('aria-label');
        checks.landscape=innerWidth>innerHeight;
        checks.hiddenUI=[...document.querySelectorAll('.ui')].every(el=>getComputedStyle(el).display==='none');
        menu.querySelector('[data-app-action=fish]').click();checks.fishPanel=document.querySelector('dialog').open&&!!document.querySelector('#school-form');
        const zoomLocked=()=>document.querySelector('meta[name=viewport]').content.includes('maximum-scale=1')&&document.querySelector('meta[name=viewport]').content.includes('user-scalable=no');
        checks.fishZoomLocked=zoomLocked()&&getComputedStyle(document.querySelector('dialog')).touchAction==='pan-x pan-y';
        checks.numberInputNoAutoZoom=parseFloat(getComputedStyle(document.querySelector('[data-species-count]')).fontSize)>=16;
        document.querySelector('dialog').close();await new Promise(requestAnimationFrame);
        checks.viewportRestored=!document.querySelector('meta[name=viewport]').content.includes('user-scalable=no');
        menu.querySelector('[data-app-action=settings]').click();
        checks.settingsZoomLocked=zoomLocked();
        const pinch=new Event('gesturestart',{cancelable:true});document.querySelector('dialog').dispatchEvent(pinch);
        checks.pinchBlocked=pinch.defaultPrevented;
        const twoFingers=new Event('touchmove',{cancelable:true});Object.defineProperty(twoFingers,'touches',{value:[{},{}]});document.querySelector('dialog').dispatchEvent(twoFingers);
        const singleFinger=new Event('touchmove',{cancelable:true});Object.defineProperty(singleFinger,'touches',{value:[{}]});document.querySelector('dialog').dispatchEvent(singleFinger);
        checks.multiTouchBlocked=twoFingers.defaultPrevented;checks.singleFingerAllowed=!singleFinger.defaultPrevented;
        checks.settingsPanel=document.querySelector('dialog').open&&!!document.querySelector('#settings-feed')&&!!document.querySelector('#settings-sound');
        checks.noFullscreen=!document.querySelector('#fullscreen')&&!menu.querySelector('[data-app-action=fullscreen]');
        checks.hiddenSettings=['turtles','crabs','silverCarp','butterflies','names'].every(key=>!document.querySelector(`[data-setting="${key}"]`))&&!document.querySelector('[data-sound="weatherSound"]')&&!document.querySelector('[data-vol="weatherVol"]');
        checks.noTips=!document.querySelector('#panel-content .dialog-footer')&&!document.querySelector('#panel-content p.small-note');
        await new Promise(requestAnimationFrame);
        const rail=document.querySelector('.background-grid'),last=rail.querySelector('.background-tile:last-child'),previous=activeBackground;
        checks.horizontalBackgrounds=rail.scrollWidth>rail.clientWidth&&getComputedStyle(rail).display==='flex';
        rail.scrollLeft=rail.scrollWidth;await new Promise(requestAnimationFrame);
        checks.lastBackgroundReachable=last.getBoundingClientRect().right<=rail.getBoundingClientRect().right+1;
        last.click();for(let i=0;i<100&&activeBackground!==last.dataset.background;i++)await new Promise(r=>setTimeout(r,50));
        checks.backgroundSelection=activeBackground===last.dataset.background&&last.getAttribute('aria-checked')==='true';
        await selectBackground(previous,{notify:false});rail.scrollLeft=0;

        const originalFeed=feedMode;setFeedMode(true,{save:false,notify:false});
        document.querySelector('#settings-feed').click();const meals=daily.count;feedAt(innerWidth/2,innerHeight/2);
        checks.feedToggle=!feedMode&&daily.count===meals;
        checks.feedSaved=JSON.parse(localStorage.getItem('bichi-pond-v1')).settings.feedOn===false;
        setFeedMode(originalFeed,{notify:false});
        const originalActive=sound.active,originalSound=settings.soundOn,originalSetActive=sound.setActive;
        sound.setActive=async function(on){this.active=on;return on;};
        const audio=document.querySelector('#settings-sound');audio.click();await new Promise(r=>setTimeout(r,30));
        checks.soundToggle=sound.active!==originalActive&&audio.checked===sound.active;
        checks.soundSaved=JSON.parse(localStorage.getItem('bichi-pond-v1')).settings.soundOn===sound.active;
        audio.click();await new Promise(r=>setTimeout(r,30));
        sound.setActive=originalSetActive;sound.active=originalActive;settings.soundOn=originalSound;updateSoundButton(originalActive);persist();
        document.querySelector('dialog').close();menu.open=true;
        const before=daily.count;canvas.dispatchEvent(new PointerEvent('pointerdown',{bubbles:true,cancelable:true,clientX:innerWidth/2,clientY:innerHeight/2}));
        checks.dismissWithoutFeeding=!menu.open&&daily.count===before;
        if(showFish)openPanel('fish');else if(showSettings)openPanel('settings');else menu.open=true;
        return JSON.stringify({checks,actions,renderer:renderer?.kind,feedOn:settings.feedOn});
        """, arguments: ["showSettings": ProcessInfo.processInfo.environment["BICHI_SETTINGS_PREVIEW"] == "1", "showFish": ProcessInfo.processInfo.environment["BICHI_FISH_PREVIEW"] == "1"], in: nil, in: .page) { result in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                if case .success(let value) = result, let raw = value as? String,
                   var object = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [String: Any],
                   var checks = object["checks"] as? [String: Any] {
                    let scroll = self.web.scrollView
                    let shouldLock = ProcessInfo.processInfo.environment["BICHI_SETTINGS_PREVIEW"] == "1" || ProcessInfo.processInfo.environment["BICHI_FISH_PREVIEW"] == "1"
                    checks["nativeRespectsViewportLimits"] = !self.web.configuration.ignoresViewportScaleLimits
                    checks["nativeScaleLocked"] = !shouldLock || (abs(scroll.maximumZoomScale - scroll.minimumZoomScale) < 0.001 && abs(scroll.zoomScale - 1) < 0.001)
                    object["checks"] = checks
                    object["nativeScaleRange"] = [scroll.minimumZoomScale, scroll.maximumZoomScale, scroll.zoomScale]
                    if let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]), let report = String(data: data, encoding: .utf8) {
                        self.writeDebugReport(.success(report), name: "apple-smoke.json"); return
                    }
                }
                self.writeDebugReport(result, name: "apple-smoke.json")
            }
        }
    }
    private func runFishSmoke() {
        web.callAsyncJavaScript("""
        for(let i=0;i<60&&!renderer;i++)await new Promise(r=>setTimeout(r,200));
        const checks={},original=simulation.fish[0],name=original.name,meals=original.eaten;
        openPanel('fish');
        checks.list=document.querySelectorAll('.species-list>.species-row').length===11;
        checks.advancedHidden=!document.querySelector('.fish-customizer')&&!document.querySelector('#fish-grid')&&!document.querySelector('#preview');
        const setCount=(id,n)=>{const input=document.querySelector(`[data-species-count="${id}"]`);input.value=n;input.dispatchEvent(new Event('input',{bubbles:true}));};
        for(const s of SPECIES)setCount(s.id,0);
        checks.zeroBlocked=document.querySelector('#school-form button[type=submit]').disabled;
        setCount('guppy',61);checks.capacityBlocked=document.querySelector('#school-form button[type=submit]').disabled;
        document.querySelector('#school-defaults').click();
        checks.defaultInputs=[...document.querySelectorAll('[data-species-count]')].every(input=>input.value==='3');
        document.querySelector('#school-form').requestSubmit();
        checks.defaultCounts=simulation.fish.length===33&&SPECIES.every(s=>simulation.fish.filter(f=>(f.species||'koi')===s.id).length===3);
        checks.retained=simulation.fish.includes(original)&&original.name===name&&original.eaten===meals;
        const gold=document.querySelector('[data-species-size="goldfish"]');gold.value='1.25';gold.dispatchEvent(new Event('input',{bubbles:true}));
        let color=document.querySelector('[data-species-color="goldfish"]');color.value='#457bdd';color.dispatchEvent(new Event('input',{bubbles:true}));
        document.querySelector('#school-form').requestSubmit();
        checks.groupSize=simulation.fish.filter(f=>f.species==='goldfish').every(f=>f.size===1.25);
        checks.groupColor=simulation.fish.filter(f=>f.species==='goldfish').every(f=>f.color==='#457bdd'&&f.spriteReady);
        const sample=simulation.fish.find(f=>f.species==='goldfish'),layers=PondArt.fishLayers(sample.palette,sample.seed,3,sample.species,sample.color);
        const raw=PondArt.fishLayers(sample.palette,sample.seed,3,sample.species),pixel=(Math.floor((PondCore.BODY.half+2)*3)*layers.W+Math.floor(-PondCore.BODY.left*3))*4;
        checks.coloredTexture=layers!==raw&&layers.albedo.data[pixel+2]>layers.albedo.data[pixel]*1.5;
        document.querySelector('[data-reset-color="goldfish"]').click();document.querySelector('#school-form').requestSubmit();
        checks.resetColor=simulation.fish.filter(f=>f.species==='goldfish').every(f=>!f.color);
        color=document.querySelector('[data-species-color="goldfish"]');color.value='#457bdd';color.dispatchEvent(new Event('input',{bubbles:true}));document.querySelector('#school-form').requestSubmit();
        const next=JSON.parse(localStorage.getItem('bichi-pond-v1'));next.rev=Date.now()+1000;
        const external=next.fish.find(f=>f.species==='molly');external.color='#d46fa5';applyExternalSave(JSON.stringify(next));persist();
        checks.externalSync=simulation.fish.find(f=>f.id===external.id).color==='#d46fa5';
        for(let i=0;i<60;i++)simulation.step(1/60);
        checks.rendered=simulation.allFish.every(f=>f.spriteReady&&f.spine&&PondCore.fishPose(f,f.size*simulation.scale).every(Number.isFinite));
        const stored=JSON.parse(localStorage.getItem('bichi-pond-v1')),clean=sanitizeSave(stored);
        checks.roundTrip=clean.fish.every((f,i)=>f.species===(simulation.fish[i].species||'koi')&&f.size===simulation.fish[i].size&&f.color===simulation.fish[i].color);
        openPanel('fish');
        return JSON.stringify({checks,fish:stored.fish,renderer:renderer.kind,background:settings.background});
        """, arguments: [:], in: nil, in: .page) { result in self.writeDebugReport(result, name: "fish-smoke.json") }
    }
    private func runFishReopen() {
        web.callAsyncJavaScript("""
        for(let i=0;i<60&&!renderer;i++)await new Promise(r=>setTimeout(r,200));
        return JSON.stringify({fish:simulation.fish.map(({id,species,color,name,size,eaten})=>({id,species:species||'koi',color,name,size,eaten})),renderer:renderer.kind,
          allDrawn:simulation.allFish.every(f=>f.spriteReady&&f.spine)});
        """, arguments: [:], in: nil, in: .page) { result in self.writeDebugReport(result, name: "fish-reopen.json") }
    }
    private func writeDebugReport(_ result: Result<Any, Error>, name: String) {
        let report: String
        switch result { case .success(let value): report = value as? String ?? "Missing report"
        case .failure(let error): report = String(describing: error) }
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        if var object = try? JSONSerialization.jsonObject(with: Data(report.utf8)) as? [String: Any],
           let catalog = object.removeValue(forKey: "catalog") as? String,
           let payload = catalog.split(separator: ",").last, let bytes = Data(base64Encoded: String(payload)) {
            try? bytes.write(to: directory.appendingPathComponent("fish-catalog.png"))
            if let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]) {
                try? data.write(to: directory.appendingPathComponent(name)); return
            }
        }
        try? report.write(to: directory.appendingPathComponent(name), atomically: true, encoding: .utf8)
    }
    private func runBackdropSmoke() {
        web.callAsyncJavaScript("""
        for(let i=0;i<60&&!renderer;i++)await new Promise(r=>setTimeout(r,200));
        const originalRenderer=renderer,fishIDs=simulation.fish.map(f=>f.id).join(','),meals=daily.count,results=[];
        for(const theme of PondThemes.THEMES){
          const loaded=await selectBackground(theme.id,{notify:false});
          results.push({id:theme.id,loaded,selected:settings.background===theme.id,
            sameRenderer:renderer===originalRenderer,sameFish:simulation.fish.map(f=>f.id).join(',')===fishIDs,
            sameMeals:daily.count===meals,saved:JSON.parse(localStorage.getItem('bichi-pond-v1')).settings.background===theme.id,
            floaters:scene.floaters.length,obstacles:simulation.obstacles.length});
        }
        const originalLoader=loadBackdrop;
        loadBackdrop=()=>Promise.reject(Error('simulated image failure'));
        const before=activeBackground,failed=!(await selectBackground('coral',{notify:false}))&&activeBackground===before;
        loadBackdrop=async id=>{if(id==='lagoon')await new Promise(r=>setTimeout(r,80));return originalLoader(id);};
        await Promise.all([selectBackground('lagoon',{notify:false}),selectBackground('coral',{notify:false})]);
        const latestWins=activeBackground==='coral';loadBackdrop=originalLoader;
        openPanel('settings');
        return JSON.stringify({results,failedLoadKeepsPrevious:failed,latestWins,
          selected:activeBackground,pickerCount:document.querySelectorAll('[data-background]').length,renderer:renderer.kind});
        """, arguments: [:], in: nil, in: .page) { result in
            let report: String
            switch result { case .success(let value): report = value as? String ?? "Missing report"
            case .failure(let error): report = String(describing: error) }
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("background-smoke.json")
            try? report.write(to: url, atomically: true, encoding: .utf8)
        }
    }
    private func runWidgetSmoke() {
        guard #available(iOS 17.0, *) else { return }
        Task { @MainActor in
            do {
                let store = PondWidgetStore(), before = try store.snapshot()
                _ = try await FeedPondIntent().perform()
                _ = try await FeedPondIntent().perform()
                let after = try store.snapshot()
                syncWidgetFeeds()
                syncWidgetFeeds() // Native retries must not double-count.
                web.evaluateJavaScript("JSON.stringify({daily,widgetDaily,fish:simulation.fish.length})") { value, error in
                    var report: [String: Any] = ["intentFeed": after.feedCount == before.feedCount + 2,
                        "sharedFish": after.fish.count, "expectedFeedCount": after.feedCount]
                    if let value = value as? String, let data = value.data(using: .utf8),
                       let page = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       let daily = page["daily"] as? [String: Any] {
                        report["webFeedCount"] = daily["count"]
                        report["syncedWithoutDuplicates"] = daily["count"] as? Int == after.feedCount
                        report["web"] = page
                    } else { report["error"] = String(describing: error) }
                    let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("widget-smoke.json")
                    if let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]) { try? data.write(to: url) }
                }
            } catch { NSLog("Widget smoke failed: %@", error.localizedDescription) }
        }
    }
    #endif
}

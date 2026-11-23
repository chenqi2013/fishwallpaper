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
        guard ProcessInfo.processInfo.environment["BICHI_SELFTEST"] == "1" else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            self?.web.evaluateJavaScript("""
            (() => {
              const before = daily.count;
              pondTap(innerWidth / 2, innerHeight / 2);
              document.querySelector('[data-panel=fish]').click();
              const panel = document.querySelector('dialog').open;
              document.querySelector('dialog').close();
              pondControl.set({weather:'rain'});
              pondControl.pause(true);
              const paused = pondControl.state().paused;
              pondControl.pause(false);
              const menu = document.querySelector('#app-menu');
              const actions = [...menu.querySelectorAll('[data-app-action]')].map(b=>b.dataset.appAction);
              const hiddenUI = [...document.querySelectorAll('.ui')].every(el=>getComputedStyle(el).display==='none');
              const originalFeed = feedMode;
              menu.querySelector('[data-app-action=feed]').click();
              const feedToggle = feedMode !== originalFeed;
              menu.querySelector('[data-app-action=feed]').click();
              menu.querySelector('[data-app-action=settings]').click();
              const settingsPanel = document.querySelector('dialog').open && document.querySelector('#panel-title').textContent==='池塘设置';
              document.querySelector('dialog').close();
              menu.querySelector('[data-app-action=fullscreen]').click();
              const fullscreen = zen && getComputedStyle(menu).display!=='none';
              menu.querySelector('[data-app-action=fullscreen]').click();
              const exitFullscreen = !zen;
              menu.open=true;
              const countBeforeDismiss=daily.count;
              canvas.dispatchEvent(new PointerEvent('pointerdown',{bubbles:true,cancelable:true,clientX:innerWidth/2,clientY:innerHeight/2}));
              const dismissWithoutFeeding=!menu.open && daily.count===countBeforeDismiss;
              menu.open=true; // Leave the Debug self-test at the menu for visual QA.
              return JSON.stringify({fish:simulation.fish.length,renderer:renderer?.constructor.name,
                width:canvas.width,height:canvas.height,feed:daily.count===before+1,panel,
                saved:!!localStorage.getItem('bichi-pond-v1'),weather:pondControl.state().weather,paused,
                food:simulation.food.length,landscape:innerWidth>innerHeight,hiddenUI,actions,
                feedToggle,settingsPanel,fullscreen,exitFullscreen,dismissWithoutFeeding});
            })()
            """) { result, error in
                let report = (result as? String) ?? "ERROR: \(String(describing: error))"
                let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("apple-smoke.json")
                try? report.write(to: url, atomically: true, encoding: .utf8)
                NSLog("BICHI_SELFTEST %@", report)
            }
        }
        #endif
    }
    #if DEBUG
    private func runFishSmoke() {
        web.callAsyncJavaScript("""
        for(let i=0;i<60&&!renderer;i++)await new Promise(r=>setTimeout(r,200));
        const checks={},original=simulation.fish[0],originalSize=original.size,originalMeals=original.eaten;
        openPanel('fish');
        checks.cards=document.querySelectorAll('[data-species-card]').length===11;
        const setCount=(id,n)=>{const input=document.querySelector(`[data-species-count="${id}"]`);input.value=n;input.dispatchEvent(new Event('input',{bubbles:true}));};
        for(const s of SPECIES)setCount(s.id,0);
        checks.zeroBlocked=document.querySelector('#school-form button[type=submit]').disabled;
        setCount('guppy',61);checks.capacityBlocked=document.querySelector('#school-form button[type=submit]').disabled;
        for(const s of SPECIES)setCount(s.id,2);
        const gold=document.querySelector('[data-species-size="goldfish"]');gold.value='1.35';gold.dispatchEvent(new Event('input',{bubbles:true}));
        document.querySelector('#school-form').requestSubmit();
        checks.counts=SPECIES.every(s=>simulation.fish.filter(f=>(f.species||'koi')===s.id).length===2);
        checks.retained=simulation.fish.includes(original)&&original.eaten===originalMeals&&original.size===originalSize;
        checks.groupSize=simulation.fish.filter(f=>f.species==='goldfish').every(f=>f.size===1.35);
        const guppy=simulation.fish.find(f=>f.species==='guppy'),slider=document.querySelector(`[data-fish-size="${guppy.id}"]`);
        slider.value='1.1';slider.dispatchEvent(new Event('input',{bubbles:true}));slider.dispatchEvent(new Event('change',{bubbles:true}));
        checks.individualSize=guppy.size===1.1;
        document.querySelector('.fish-customizer').open=true;
        const select=document.querySelector('#fish-species');select.value='clownfish';select.dispatchEvent(new Event('change',{bubbles:true}));
        checks.customSpecies=previewFish.species==='clownfish'&&document.querySelector('.koi-options').hidden;
        document.querySelector('#fish-quantity').value='2';document.querySelector('#fish-name').value='泡泡';document.querySelector('#add-fish-form').requestSubmit();
        checks.batchAdd=simulation.fish.filter(f=>f.species==='clownfish').length===4&&simulation.fish.some(f=>f.name==='泡泡1');
        const release=document.querySelector('.release-fish');release.click();release.click();
        checks.release=simulation.fish.length===23&&document.querySelector('[data-species-count="koi"]').value==='1';
        const next=JSON.parse(localStorage.getItem('bichi-pond-v1'));next.rev=Date.now()+1000;
        const external=next.fish.find(f=>f.species==='betta');external.size=1.2;external.name='蓝宝';applyExternalSave(JSON.stringify(next));persist();
        checks.externalSync=simulation.fish.find(f=>f.id===external.id).size===1.2&&simulation.fish.some(f=>f.name==='蓝宝');
        for(let i=0;i<60;i++)simulation.step(1/60);
        checks.rendered=simulation.allFish.every(f=>f.spriteReady&&f.spine&&PondCore.fishPose(f,f.size*simulation.scale).every(Number.isFinite));
        const stored=JSON.parse(localStorage.getItem('bichi-pond-v1')),clean=sanitizeSave(stored);
        checks.roundTrip=clean.fish.every((f,i)=>f.species===(simulation.fish[i].species||'koi')&&f.size===simulation.fish[i].size);
        openPanel('fish');
        const catalog=document.createElement('canvas');catalog.width=1080;catalog.height=680;
        const ctx=catalog.getContext('2d');ctx.fillStyle='#e7eee4';ctx.fillRect(0,0,1080,680);
        SPECIES.forEach((info,i)=>{const x=(i%3)*360,y=Math.floor(i/3)*170,f=createSpeciesFish(info.id,i,randomSeed(42));f.palette=0;f.size=1;f.phase=1;
          ctx.fillStyle='#365346';ctx.font='22px sans-serif';ctx.fillText(info.name,x+24,y+35);
          PondScene.drawKoi2D(ctx,f,fishCanvas(f),sprites,x+205,y+102,0,2.55,.3);});
        return JSON.stringify({checks,fish:stored.fish,renderer:renderer.kind,background:settings.background,catalog:catalog.toDataURL()});
        """, arguments: [:], in: nil, in: .page) { result in self.writeFishReport(result, name: "fish-smoke.json") }
    }
    private func runFishReopen() {
        web.callAsyncJavaScript("""
        for(let i=0;i<60&&!renderer;i++)await new Promise(r=>setTimeout(r,200));
        return JSON.stringify({fish:simulation.fish.map(({id,species,name,size,eaten})=>({id,species:species||'koi',name,size,eaten})),renderer:renderer.kind,
          allDrawn:simulation.allFish.every(f=>f.spriteReady&&f.spine)});
        """, arguments: [:], in: nil, in: .page) { result in self.writeFishReport(result, name: "fish-reopen.json") }
    }
    private func writeFishReport(_ result: Result<Any, Error>, name: String) {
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

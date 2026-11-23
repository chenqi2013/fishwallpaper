import SwiftUI
import WebKit

@main
struct PondApp: App {
    var body: some Scene { WindowGroup { PondView().ignoresSafeArea() } }
}

struct PondView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> PondController { PondController() }
    func updateUIViewController(_ controller: PondController, context: Context) {}
}

private final class SaveHandler: NSObject, WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        if let raw = message.body as? String, raw.utf8.count < 2_000_000 {
            UserDefaults.standard.set(raw, forKey: "pondBackup")
        }
    }
}

final class PondController: UIViewController, WKNavigationDelegate {
    private var web: WKWebView!
    private let errorLabel = UILabel()
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.35, green: 0.48, blue: 0.4, alpha: 1)
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.userContentController.add(SaveHandler(), name: "pond")
        // Keep a native backup as well as WKWebView's persistent local storage.
        if let raw = UserDefaults.standard.string(forKey: "pondBackup"),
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
        NotificationCenter.default.addObserver(self, selector: #selector(foreground), name: UIApplication.willEnterForegroundNotification, object: nil)
    }
    deinit { NotificationCenter.default.removeObserver(self) }
    @objc private func background() { web.evaluateJavaScript("persist(); window.pondControl?.pause(true)") }
    @objc private func foreground() { web.evaluateJavaScript("window.pondControl?.pause(false)") }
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
        #if DEBUG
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
              return JSON.stringify({fish:simulation.fish.length,renderer:renderer?.constructor.name,
                width:canvas.width,height:canvas.height,feed:daily.count===before+1,panel,
                saved:!!localStorage.getItem('bichi-pond-v1'),weather:pondControl.state().weather,paused,
                food:simulation.food.length});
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
}

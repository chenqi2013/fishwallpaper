import AppKit
import WebKit
import CryptoKit

// Export the app's actual procedural textures for the native Watch renderer.
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let destination = root.appendingPathComponent("assets/watch-fish", isDirectory: true)
let core = try String(contentsOf: root.appendingPathComponent("core.js"), encoding: .utf8)
let art = try String(contentsOf: root.appendingPathComponent("art.js"), encoding: .utf8)
let themes = try String(contentsOf: root.appendingPathComponent("themes.js"), encoding: .utf8)
let digest = SHA256.hash(data: Data((core + art + themes + "watch-export-v3").utf8)).map { String(format: "%02x", $0) }.joined()
let manifest = destination.appendingPathComponent("manifest.json")
if let data = try? Data(contentsOf: manifest),
   let previous = try? JSONSerialization.jsonObject(with: data) as? [String: Any], previous["sourceHash"] as? String == digest,
   let species = previous["species"] as? [[String: Any]], species.count == 41,
   species.allSatisfy({ FileManager.default.fileExists(atPath: destination.appendingPathComponent($0["texture"] as? String ?? "missing").path) }),
   (0..<8).allSatisfy({ FileManager.default.fileExists(atPath: destination.appendingPathComponent("koi-\($0).png").path) }),
   ["fin.png", "pellet.png", "glow.png", "ring.png"].allSatisfy({ FileManager.default.fileExists(atPath: destination.appendingPathComponent($0).path) }) {
    print("Watch fish textures match app art."); exit(0)
}
final class Exporter: NSObject, WKNavigationDelegate {
    var completed = false
    var failure: String?
    let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
    func run() {
        web.navigationDelegate = self
        web.loadHTMLString("<html><head><script>\(core)</script><script>\(art)</script><script>\(themes)</script></head><body></body></html>", baseURL: root)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        web.evaluateJavaScript("""
        (()=>{
          const profiles=Array.from({length:8},(_,i)=>{
            const f={species:'koi',palette:i%7,seed:42+i*101,size:1,marks:[]};
            const sprite=PondArt.fishSprite(f,4),pal=PondCore.fishPalette(f);
            return {id:i,texture:`koi-${i}.png`,palette:f.palette,seed:f.seed,finColor:pal.fin,
              widths:Array.from({length:17},(_,j)=>PondArt.halfWidth(34-j*92/16,PondArt.girthOf(f.seed),pal.kind)),png:sprite.toDataURL('image/png')};
          });
          const species=PondCore.SPECIES.map((info,i)=>{
            const seed=42+i*101,f={species:info.id,palette:0,seed,size:1,marks:[]},pal=PondCore.fishPalette(f);
            return {id:info.id,name:info.name,texture:`species-${info.id}.png`,finColor:pal.fin,base:pal.base,size:info.size,cruise:info.cruise||1,
              widths:Array.from({length:17},(_,j)=>PondArt.halfWidth(34-j*92/16,PondArt.girthOf(seed),pal.kind)),png:PondArt.fishSprite(f,4).toDataURL('image/png')};
          });
          const props=PondArt.miscSprites();
          return JSON.stringify({profiles,species,fin:props.fin.canvas.toDataURL('image/png'),
            props:{pellet:props.pellet.canvas.toDataURL('image/png'),glow:props.dot.canvas.toDataURL('image/png'),ring:props.ring.canvas.toDataURL('image/png')},
            water:Object.fromEntries(PondThemes.THEMES.map(t=>[t.id,{tint:t.water,caustic:t.caustic,fullTank:!!t.fullTank}])),body:{width:96,height:28,nose:34,length:92,segments:16}});
        })()
        """) { [self] result, error in
            defer { completed = true }
            do {
                if let error { throw error }
                guard let raw = result as? String, var object = try JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [String: Any],
                      var profiles = object["profiles"] as? [[String: Any]] else { throw NSError(domain: "WatchArt", code: 1) }
                try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
                func savePNG(_ url: String, name: String) throws {
                    guard let encoded = url.split(separator: ",").last, let bytes = Data(base64Encoded: String(encoded)) else { throw NSError(domain: "WatchArt", code: 2) }
                    try bytes.write(to: destination.appendingPathComponent(name), options: .atomic)
                }
                for i in profiles.indices {
                    try savePNG(profiles[i].removeValue(forKey: "png") as! String, name: profiles[i]["texture"] as! String)
                }
                var species = object["species"] as! [[String: Any]]
                for i in species.indices {
                    try savePNG(species[i].removeValue(forKey: "png") as! String, name: species[i]["texture"] as! String)
                }
                object["species"] = species
                try savePNG(object.removeValue(forKey: "fin") as! String, name: "fin.png")
                for (name, png) in object.removeValue(forKey: "props") as! [String: String] { try savePNG(png, name: name + ".png") }
                object["profiles"] = profiles; object["sourceHash"] = digest; object["source"] = ["core.js", "art.js", "themes.js"]
                try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]).write(to: manifest, options: .atomic)
                print("Exported 8 Watch fish textures and fins directly from app art.")
            } catch { failure = error.localizedDescription }
        }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failure = error.localizedDescription; completed = true
    }
}
NSApplication.shared.setActivationPolicy(.prohibited)
let exporter = Exporter(); exporter.run()
let deadline = Date().addingTimeInterval(40)
while !exporter.completed && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
if let error = exporter.failure { fputs("Watch art export failed: \(error)\n", stderr); exit(1) }
if !exporter.completed { fputs("Watch art export timed out\n", stderr); exit(1) }

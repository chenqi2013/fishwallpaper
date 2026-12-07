import AppKit
import ScreenSaver
import SpriteKit
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let prefs=ScreenSaverDefaults(forModuleWithName:"com.bichi.koipond.screensaver")!
let previous=prefs.object(forKey:"pondSave")
if CommandLine.arguments.count>3 { prefs.set(try! String(contentsOfFile:CommandLine.arguments[3],encoding:.utf8),forKey:"pondSave");prefs.synchronize() }
let bundle = Bundle(url: URL(fileURLWithPath: CommandLine.arguments[1]))!
try bundle.loadAndReturnError()
let type = bundle.principalClass as! ScreenSaverView.Type
let saver = type.init(frame: NSRect(x: 0,y: 0,width: 1180,height: 740), isPreview: true)!
let window = NSWindow(contentRect: saver.frame,styleMask:[.titled,.closable],backing:.buffered,defer:false)
window.title = "LivingFish Screen Saver Test"; window.contentView=saver; window.center();window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps:true);saver.startAnimation()
DispatchQueue.main.asyncAfter(deadline:.now()+4){
 let json=saver.perform(NSSelectorFromString("diagnosticsJSON"))!.takeUnretainedValue() as! String
 print(json)
 let data=Data(json.utf8);try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[2]+"/saver-results.json"))
 if let sk=saver.subviews.first as? SKView,let scene=sk.scene,let texture=sk.texture(from:scene){
  let rep=NSBitmapImageRep(cgImage:texture.cgImage())
  try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[2]+"/saver-preview.png"))
 }
 saver.stopAnimation()
 if CommandLine.arguments.count>3 { if let previous {prefs.set(previous,forKey:"pondSave")}else{prefs.removeObject(forKey:"pondSave")};prefs.synchronize() }
 app.terminate(nil)
}
app.run()

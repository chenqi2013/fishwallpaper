import Foundation
import CoreText
import CoreGraphics
import ImageIO

@main
struct PondWidgetAnimationTests {
    static func main() throws {
        let project = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let resources = project.appendingPathComponent("native/apple/WidgetAnimation")
        func expect(_ value: Bool, _ message: String) { precondition(value, message) }
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: resources.appendingPathComponent("catalog.json"))) as! [String: Any]
        let names = catalog["fonts"] as! [String]
        expect(names.count == 1505, "41 species, seven koi colors, two sizes and the shutter")
        expect(names.allSatisfy { FileManager.default.fileExists(atPath: resources.appendingPathComponent($0 + ".ttf").path) }, "All fonts must be bundled")
        for path in ["Widget/Info.plist"] {
            let info = try PropertyListSerialization.propertyList(from: Data(contentsOf: project.appendingPathComponent("native/apple/" + path)), format: nil) as! [String: Any]
            expect(info["UIAppFonts"] as? [String] == names.map { "WidgetAnimation/" + $0 + ".ttf" }, "The extension must advertise all bundled fonts")
        }
        let name = "PondWatch4_s_koi0"
        for lane in 0..<16 { expect(PondWidgetAnimation.register(name + "_\(lane)", resources: resources), "Bundled font must load") }
        for lane in 0..<16 {
            let font = PondWidgetAnimation.font(name: name, lane: lane, size: 170)
            for seconds in 0..<60 {
                let text = String(format: "%02d", seconds)
                let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTLigatureAttributeName as String): 0]))
                let runs = CTLineGetGlyphRuns(line) as! [CTRun]
                expect(runs.count == 1 && CTRunGetGlyphCount(runs[0]) == 1, "Seconds must form one animated glyph")
                var glyph: CGGlyph = 0
                CTRunGetGlyphs(runs[0], CFRange(location: 0, length: 1), &glyph)
                let actual = CTFontCopyNameForGlyph(font, glyph) as String?
                expect(actual == String(format: "f%03d", PondWidgetMotion.frame(font: lane, seconds: seconds)), "Every font lane must select the correct frame, got \(actual ?? "nil")")
            }
        }
        for tick in 0..<1920 {
            let t = Double(tick) / 32 + 60.001
            func visible(_ i: Int) -> Bool { Int(floor(t - Double(i) / 8)) % 2 == 0 }
            let lower = (1..<8).filter { visible($0) }.last ?? 0
            let upper = visible(-8) ? (8..<16).filter { visible($0) }.last : nil
            expect((upper ?? lower) == Int(floor(t.truncatingRemainder(dividingBy: 2) * 8)), "Opaque stacks must reveal frames in order and always retain a visible base")
        }
        // All fish share the same two shutter timers per lane, even with different swim phases.
        for lane in 0..<16 {
            for phase in 0..<480 {
                let base = PondWidgetMotion.frame(font: lane, seconds: 59)
                let shifted = lane + phase
                let frame = PondWidgetMotion.frame(font: shifted % 16, seconds: (59 + shifted / 16 * 2) % 60)
                expect(frame == (base + phase) % 480, "Shared shutters must preserve each fish's phase")
            }
        }
        func draw(_ seconds: Int, color: CGColor) -> CGImage {
            let c = CGContext(data: nil, width: 384, height: 384, bitsPerComponent: 8, bytesPerRow: 384*4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            let font = PondWidgetAnimation.font(name: name, lane: 0, size: 384)
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: String(format: "%02d", seconds % 60), attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): color]))
            c.textPosition = .zero; CTLineDraw(line, c)
            return c.makeImage()!
        }
        let red = draw(0, color: CGColor(red: 0.85, green: 0.1, blue: 0.1, alpha: 1))
        let blue = draw(0, color: CGColor(red: 0.1, green: 0.3, blue: 0.9, alpha: 1))
        let later = draw(6, color: CGColor(red: 0.85, green: 0.1, blue: 0.1, alpha: 1))
        let pixels = red.dataProvider!.data! as Data
        expect(pixels.contains { $0 != 0 }, "The Watch texture glyph must paint fish pixels")
        let repeated = draw(60, color: CGColor(red: 0.85, green: 0.1, blue: 0.1, alpha: 1))
        expect(pixels != draw(30, color: CGColor(gray: 1, alpha: 1)).dataProvider!.data! as Data, "The slower swim must not repeat at 30 seconds")
        expect(pixels == repeated.dataProvider!.data! as Data, "The 60-second loop must return to the same frame")
        let lit = stride(from: 3, to: pixels.count, by: 4).filter { pixels[$0] > 0 }
        expect(lit.allSatisfy { let x = ($0 / 4) % 384; return x > 8 && x < 376 }, "Glyph bearings must preserve the swimming position")
        let colors = Set(stride(from: 0, to: pixels.count, by: 4).filter { pixels[$0+3] > 180 }.map { UInt32(pixels[$0]) << 16 | UInt32(pixels[$0+1]) << 8 | UInt32(pixels[$0+2]) })
        expect(colors.count > 32, "The original Watch markings and shading must render, not just the shadow or a flat silhouette")
        expect(pixels != later.dataProvider!.data! as Data, "The animation must still move after six seconds")
        if let path = ProcessInfo.processInfo.environment["POND_WIDGET_QA"] {
            let folder = URL(fileURLWithPath: path)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for (name, image) in [("vector-red",red),("vector-blue",blue),("vector-later",later)] {
                let dest = CGImageDestinationCreateWithURL(folder.appendingPathComponent(name + ".png") as CFURL, "public.png" as CFString, 1, nil)!
                CGImageDestinationAddImage(dest, image, nil); CGImageDestinationFinalize(dest)
            }
        }
        print("PASS: 1505 bundled Watch fonts, 960 frame/lane combinations, shared phases, opaque frame stacks, Watch textures, required ligatures, 60s loop")
    }
}

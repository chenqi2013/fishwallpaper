#!/usr/bin/env swift
// Prepare Aqualume's platform icon sizes from one opaque, full-bleed master.
import AppKit
import Foundation

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let masterURL = root.appendingPathComponent("assets/branding/aqualume-icon-master.png")
guard let source = NSImage(contentsOf: masterURL), source.size.width == source.size.height else {
    fatalError("Missing square icon master: \(masterURL.path)")
}
let navy = NSColor(srgbRed: 0.025, green: 0.075, blue: 0.14, alpha: 1)
func png(_ size: Int, opaque: Bool = true, draw: (NSRect) -> Void) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.bitmapData!.initialize(repeating: 0, count: rep.bytesPerRow * size)
    let previous = NSGraphicsContext.current
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    context.imageInterpolation = .high; context.shouldAntialias = true
    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    if opaque { navy.setFill(); rect.fill() }
    draw(rect)
    NSGraphicsContext.current = previous
    if opaque {
        // AppKit draws into RGBA; export an RGB bitmap with no alpha channel for App Store icons.
        let rgb = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
            bitsPerSample: 8, samplesPerPixel: 3, hasAlpha: false, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let input = rep.bitmapData!, output = rgb.bitmapData!
        for y in 0..<size { for x in 0..<size {
            let from = y * rep.bytesPerRow + x * 4, to = y * rgb.bytesPerRow + x * 3
            output[to] = input[from]; output[to + 1] = input[from + 1]; output[to + 2] = input[from + 2]
        }}
        return rgb.representation(using: .png, properties: [:])!
    }
    return rep.representation(using: .png, properties: [:])!
}
func write(_ data: Data, _ relative: String) throws {
    let url = root.appendingPathComponent(relative)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url, options: .atomic)
}
func rounded(_ size: Int) -> Data {
    png(size, opaque: false) { rect in
        NSBezierPath(roundedRect: rect, xRadius: rect.width * 0.22, yRadius: rect.height * 0.22).addClip()
        source.draw(in: rect)
    }
}
// Apple mobile catalog: no pre-rounded corners, no alpha channel.
try write(png(1024) { source.draw(in: $0) }, "assets/app-icon.png")
try write(png(64) { source.draw(in: $0) }, "assets/favicon.png")
// macOS uses an inset tile with transparent outer padding and a small native shadow.
try write(png(1024, opaque: false) { _ in
    let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
    let path = NSBezierPath(roundedRect: tile, xRadius: 184, yRadius: 184)
    let cg = NSGraphicsContext.current!.cgContext
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -16), blur: 28, color: NSColor.black.withAlphaComponent(0.32).cgColor)
    navy.setFill(); path.fill(); cg.restoreGState()
    path.addClip(); source.draw(in: tile)
}, "assets/app-icon-macos.png")
// Legacy Android launcher icons and adaptive-mask-safe background.
for (density, size) in [("mdpi",48),("hdpi",72),("xhdpi",96),("xxhdpi",144),("xxxhdpi",192)] {
    try write(rounded(size), "android/res/mipmap-\(density)/icon.png")
}
try write(png(432) { rect in source.draw(in: rect.insetBy(dx: 40, dy: 40)) }, "android/res/drawable-nodpi/icon_bg.png")
// PNG-in-ICO, with full-range sizes and no crop of the central mark.
let sizes = [16,20,24,32,40,48,64,96,128,256], images = sizes.map { rounded($0) }
func little(_ value: Int, _ count: Int) -> Data { Data((0..<count).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) }) }
var ico = little(0,2) + little(1,2) + little(sizes.count,2)
var offset = 6 + sizes.count * 16
for (size, data) in zip(sizes, images) {
    ico.append(contentsOf: [UInt8(size % 256), UInt8(size % 256), 0, 0])
    ico.append(little(1,2)); ico.append(little(32,2)); ico.append(little(data.count,4)); ico.append(little(offset,4))
    offset += data.count
}
for data in images { ico.append(data) }
try write(ico, "native/windows/AppIcon.ico")
print("Prepared Aqualume icons for iOS, watchOS, macOS, Android, Windows and Web.")

import AppKit
import CoreGraphics

@main @MainActor struct DesktopInteractionTests {
    static func main() {
        let point = CGPoint(x: 200, y: 200), frame = CGRect(x: 0, y: 0, width: 800, height: 600)
        let finder: Int32 = 123
        func window(_ pid: Int32, _ layer: Int32, _ bounds: CGRect = frame) -> [String: Any] {
            [kCGWindowOwnerPID as String: NSNumber(value: pid), kCGWindowLayer as String: NSNumber(value: layer),
             kCGWindowBounds as String: bounds.dictionaryRepresentation, kCGWindowAlpha as String: 1.0]
        }
        let desktop = window(finder, CGWindowLevelForKey(.desktopIconWindow))
        precondition(DesktopInteraction.desktopAt(point, windows: [desktop], finderPID: finder))
        precondition(!DesktopInteraction.desktopAt(point, windows: [window(456, 0), desktop], finderPID: finder))
        precondition(!DesktopInteraction.desktopAt(point, windows: [window(finder, 0), desktop], finderPID: finder))
        precondition(!DesktopInteraction.desktopAt(point, windows: [window(456, CGWindowLevelForKey(.dockWindow)), desktop], finderPID: finder))
        precondition(DesktopInteraction.desktopAt(point, windows: [window(456, 0, CGRect(x: 500, y: 500, width: 100, height: 100)), desktop], finderPID: finder))
        precondition(!DesktopInteraction.desktopAt(point, windows: [], finderPID: finder))
        precondition(DesktopInteraction.desktopAt(point, windows: [window(456, 20), desktop], finderPID: finder, dockPID: 456, screenFrames: [frame]))
        precondition(!DesktopInteraction.desktopAt(point, windows: [window(456, 20, CGRect(x:100,y:100,width:200,height:200)), desktop], finderPID: finder, dockPID: 456, screenFrames:[frame]))
        precondition(DesktopInteraction.isTap(from: point, to: CGPoint(x: 201,y: 201), duration: 0.15))
        precondition(!DesktopInteraction.isTap(from: point, to: CGPoint(x: 300,y: 300), duration: 0.15))
        precondition(!DesktopInteraction.isTap(from: point, to: point, duration: 2))
        let monitor = DesktopInteraction()
        monitor.eventIsDesktop = nil
        var taps = 0
        monitor.enabled = { true }; monitor.isDesktop = { _ in true }; monitor.tap = { _ in taps += 1 }
        func event(_ type: CGEventType, _ point: CGPoint, _ timestamp: UInt64) -> NSEvent {
            let cg = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)!
            cg.timestamp = timestamp; return NSEvent(cgEvent: cg)!
        }
        monitor.receive(event(.leftMouseDown, point, 1_000_000_000))
        monitor.receive(event(.leftMouseUp, point, 1_100_000_000)); precondition(taps == 1)
        monitor.receive(event(.leftMouseDown, point, 2_000_000_000))
        monitor.receive(event(.leftMouseDragged, CGPoint(x:300,y:300), 2_050_000_000))
        monitor.receive(event(.leftMouseUp, point, 2_100_000_000)); precondition(taps == 1)
        monitor.enabled = { false }
        monitor.receive(event(.leftMouseDown, point, 3_000_000_000)); monitor.receive(event(.leftMouseUp, point, 3_100_000_000))
        precondition(taps == 1)
        print("PASS: desktop hit testing excludes windows, Finder windows, Dock, missing targets, drags and long presses")
    }
}

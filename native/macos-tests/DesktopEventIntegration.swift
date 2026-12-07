import AppKit
import CoreGraphics
@main @MainActor struct DesktopEventIntegration {
    static func main() {
        _ = NSApplication.shared
        let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first!
        let rows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as! [[String: Any]]
        let desktop = rows.first {
            ($0[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == finder.processIdentifier &&
            ($0[kCGWindowLayer as String] as? NSNumber)?.int32Value == CGWindowLevelForKey(.desktopIconWindow)
        }!
        func event(for row: [String: Any]) -> NSEvent {
            NSEvent.mouseEvent(with: .leftMouseDown, location: CGPoint(x: 100, y: 100), modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: (row[kCGWindowNumber as String] as! NSNumber).intValue,
                context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        }
        // Construct events as test data; never post or inject them into the system.
        precondition(DesktopInteraction.desktopEvent(event(for: desktop)))
        if let ordinary = rows.first(where: { ($0[kCGWindowLayer as String] as? NSNumber)?.intValue == 0 }) {
            precondition(!DesktopInteraction.desktopEvent(event(for: ordinary)))
        }
        print("PASS: original Finder desktop events are accepted, ordinary window events are rejected")
    }
}

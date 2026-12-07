import AppKit
import CoreGraphics

/// Read-only mouse observation: Finder and every other app keep the original event.
@MainActor
final class DesktopInteraction {
    private var monitor: Any?
    private var press: (point: CGPoint, time: TimeInterval)?
    var enabled: () -> Bool = { false }
    var tap: (CGPoint) -> Void = { _ in }
    var isDesktop: (CGPoint) -> Bool = DesktopInteraction.desktopAt
    var eventIsDesktop: ((NSEvent) -> Bool)? = DesktopInteraction.desktopEvent
    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp, .leftMouseDragged]) { [weak self] event in
            MainActor.assumeIsolated { self?.receive(event) }
        }
    }
    func stop() { if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil; press = nil }
    func receive(_ event: NSEvent) {
        guard enabled(), let point = event.cgEvent?.location else { press = nil; return }
        if event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty == false { press = nil; return }
        switch event.type {
        case .leftMouseDown: press = (eventIsDesktop?(event) ?? isDesktop(point)) ? (point, event.timestamp) : nil
        case .leftMouseDragged:
            if let first = press, hypot(point.x - first.point.x, point.y - first.point.y) > 6 { press = nil }
        case .leftMouseUp:
            defer { press = nil }
            guard let first = press, Self.isTap(from: first.point, to: point, duration: event.timestamp - first.time), (eventIsDesktop?(event) ?? isDesktop(point)) else { return }
            tap(point)
        default: break
        }
    }
    static func isTap(from: CGPoint, to: CGPoint, duration: TimeInterval) -> Bool {
        duration >= 0 && duration <= 0.8 && hypot(to.x - from.x, to.y - from.y) <= 6
    }
    static func desktopEvent(_ event: NSEvent) -> Bool {
        guard let point = event.cgEvent?.location,
              let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return false }
        // The original event's window is more precise than visual bounds during Show Desktop,
        // when macOS can leave transformed app-window bounds underneath a transparent Dock portal.
        if event.windowNumber > 0 {
            guard let rows = CGWindowListCopyWindowInfo(.optionIncludingWindow, CGWindowID(event.windowNumber)) as? [[String: Any]],
                  let row = rows.first(where: { ($0[kCGWindowNumber as String] as? NSNumber)?.intValue == event.windowNumber }) else { return false }
            return (row[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == finder.processIdentifier
                && (row[kCGWindowLayer as String] as? Int) == Int(CGWindowLevelForKey(.desktopIconWindow))
        }
        // NSEvent.cgEvent recreates an event for this process; its target PID is not
        // the original receiver. Never use that field to reject Finder's events.
        return desktopAt(point)
    }
    static func desktopAt(_ point: CGPoint) -> Bool {
        guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder",
              let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first,
              let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else { return false }
        let height = NSScreen.screens.first?.frame.height ?? 0
        let cocoa = CGPoint(x: point.x, y: height - point.y)
        guard NSScreen.screens.contains(where: { $0.visibleFrame.contains(cocoa) }) else { return false }
        let frames = NSScreen.screens.map { CGRect(x: $0.frame.minX, y: height-$0.frame.maxY, width: $0.frame.width, height: $0.frame.height) }
        let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier
        return desktopAt(point, windows: windows, finderPID: finder.processIdentifier, dockPID: dock, screenFrames: frames)
    }
    static func desktopAt(_ point: CGPoint, windows: [[String: Any]], finderPID: pid_t, dockPID: pid_t? = nil, screenFrames: [CGRect] = []) -> Bool {
        // No window titles or pixel capture: bounds, PID and window level need no recording permission.
        for entry in windows {
            guard (entry[kCGWindowAlpha as String] as? Double ?? 1) > 0.01,
                  let dictionary = entry[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: dictionary as CFDictionary), bounds.contains(point),
                  let layer = entry[kCGWindowLayer as String] as? Int,
                  layer >= Int(CGWindowLevelForKey(.desktopIconWindow)) else { continue }
            let pid = (entry[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value
            // Show Desktop leaves a transparent, screen-sized Dock portal above Finder.
            // Skip that portal, but keep rejecting the actual Dock/menu/ordinary app windows.
            if let dockPID, pid == dockPID, screenFrames.contains(where: {
                abs($0.minX-bounds.minX)<1 && abs($0.minY-bounds.minY)<1 && abs($0.width-bounds.width)<1 && abs($0.height-bounds.height)<1
            }) { continue }
            return pid == finderPID && layer == Int(CGWindowLevelForKey(.desktopIconWindow))
        }
        return false
    }
}

// Integration checks run with isolated WebKit storage and preferences.
import AppKit
import WebKit

@MainActor
extension AppDelegate {
    func runSelfTest(folder: String) {
        Task {
            var checks: [[String: Any]] = []
            func check(_ ok: Bool, _ label: String) {
                checks.append(["passed": ok, "check": label]); NSLog("SELFTEST %@ %@", ok ? "PASS" : "FAIL", label)
            }
            do {
                try await waitUntil { self.interactive?.ready == true && self.interactive?.model.settings != nil }
                guard let source = interactive else { throw PondNativeError.invalidResponse }
                check(source.model.species.count == 41, "shared native species catalog has 41 species")
                check(source.model.species.reduce(0) { $0 + $1.count } == 6, "fresh install starts with six fish")
                let initial = try await probe(source)
                check(initial["renderer"] as? String == "webgl2", "interactive aquarium renders with WebGL2")
                check(initial["htmlMenuHidden"] as? Bool == true, "native host hides the HTML controls")
                setDesktopEnabled(true)
                try await waitUntil { !self.wallpapers.isEmpty && self.wallpapers.allSatisfy { $0.1.ready } }
                check(wallpapers.count == NSScreen.screens.count, "one dynamic desktop per screen")
                check(wallpapers.allSatisfy { $0.0.level == Self.desktopLevel && $0.0.ignoresMouseEvents }, "dynamic desktops stay below icons and never intercept clicks")
                var rows = source.model.species
                rows[0].count = 2; rows[0].size = 1.5; rows[0].resize = true
                rows[0].color = "#b53bd6"; rows[0].recolor = true
                let preview = try await request(source, "preview", ["species": rows[0].id, "color": "#b53bd6"])
                check(preview.contains("data:image/png;base64,"), "native fish color preview is rendered by the shared scene")
                _ = try await request(source, "school", ["plans": rows.map(\.plan)])
                _ = try await request(source, "settings", ["background": "coral", "speed": 0.7, "quality": "eco"])
                try await Task.sleep(nanoseconds: 700_000_000)
                for (index, pair) in wallpapers.enumerated() {
                    let state = try await probe(pair.1)
                    check(state["count"] as? Int == 7 && state["color"] as? String == "#b53bd6", "fish count and color synchronize to desktop \(index)")
                    check(state["background"] as? String == "coral" && abs((state["speed"] as? Double ?? 0) - 0.7) < 0.01, "background and speed synchronize to desktop \(index)")
                    check(abs((state["relativeSize"] as? Double ?? 0) - 1.5) < 0.01, "150 percent native size reaches desktop \(index)")
                }
                let before = try await probe(wallpapers[0].1)
                try await Task.sleep(nanoseconds: 700_000_000)
                let after = try await probe(wallpapers[0].1)
                check((after["time"] as? Double ?? 0) > (before["time"] as? Double ?? 0), "desktop fish keep swimming")
                setPaused(true)
                try await Task.sleep(nanoseconds: 250_000_000)
                let paused = try await probe(wallpapers[0].1)
                try await Task.sleep(nanoseconds: 500_000_000)
                let later = try await probe(wallpapers[0].1)
                check(paused["time"] as? Double == later["time"] as? Double, "pausing stops the desktop simulation")
                let foreground = try await probe(source)
                check(foreground["paused"] as? Bool == false, "desktop pause leaves the interactive window running")
                setPaused(false)
                _ = try await request(source, "settings", ["feedOn": true, "jumpOn": false])
                try await Task.sleep(nanoseconds: 250_000_000)
                let desktop = wallpapers[0], quartz = CGPoint(x: desktop.0.frame.midX,
                    y: (NSScreen.screens.first?.frame.height ?? 0) - desktop.0.frame.midY)
                let mealBefore = try await probe(desktop.1)
                feedDesktop(at: quartz)
                try await Task.sleep(nanoseconds: 500_000_000)
                let mealAfter = try await probe(desktop.1)
                check((mealAfter["daily"] as? Int ?? 0) == (mealBefore["daily"] as? Int ?? 0) + 1,
                    "desktop click feeds once using the app gesture logic")
                _ = try await request(source, "settings", ["feedOn": false])
                try await Task.sleep(nanoseconds: 250_000_000)
                feedDesktop(at: quartz)
                try await Task.sleep(nanoseconds: 400_000_000)
                let off = try await probe(desktop.1)
                check(off["daily"] as? Int == mealAfter["daily"] as? Int, "desktop clicks honor Feeding off")
                setPaused(true); feedDesktop(at: quartz)
                try await Task.sleep(nanoseconds: 250_000_000)
                let ignored = try await probe(desktop.1)
                check(ignored["daily"] as? Int == off["daily"] as? Int, "paused desktop ignores feeding clicks")
                setPaused(false)
                let picture = try await snapshot(source.web)
                let file = try saveWallpaperImage(picture)
                check(FileManager.default.fileExists(atPath: file.path), "static wallpaper snapshot is saved successfully")
                // Never change the user's system wallpaper in this automated test.
                NotificationCenter.default.post(name: .macPondPanel, object: PondNativePanel.fish)
                try await Task.sleep(nanoseconds: 500_000_000)
                if let content = interactiveWindow?.contentView,
                   let bitmap = content.bitmapImageRepForCachingDisplay(in: content.bounds) {
                    content.cacheDisplay(in: content.bounds, to: bitmap)
                    if let png = bitmap.representation(using: .png, properties: [:]) {
                        try png.write(to: URL(fileURLWithPath: folder).appendingPathComponent("native-fish.png"))
                    }
                }
                setDesktopEnabled(false)
                check(wallpapers.isEmpty, "turning off dynamic desktop removes all background windows")
                let saved = preferences.string(forKey: "pondBackup") ?? ""
                check(saved.contains("#b53bd6") && saved.contains("coral"), "native backup retains fish and background settings")
            } catch { check(false, error.localizedDescription) }
            setDesktopEnabled(false)
            let result: [String: Any] = ["checks": checks, "failures": checks.filter { $0["passed"] as? Bool == false }.count,
                "staticSystemWallpaperChanged": false]
            try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
            if let data = try? JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys]) {
                try? data.write(to: URL(fileURLWithPath: folder).appendingPathComponent("results.json"))
            }
            NSApp.terminate(nil)
        }
    }
    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<300 {
            if condition() { return }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        throw NSError(domain: "LivingFishSelfTest", code: 1, userInfo: [NSLocalizedDescriptionKey: "Timed out waiting for aquarium"])
    }
    private func request(_ source: MacPondController, _ command: String, _ payload: [String: Any]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            source.nativeRequest(command, payload: payload) { continuation.resume(with: $0) }
        }
    }
    private func probe(_ source: MacPondController) async throws -> [String: Any] {
        let raw: Any = try await withCheckedThrowingContinuation { continuation in
            source.web.callAsyncJavaScript("""
            return {renderer:renderer?.kind,count:simulation.fish.length,color:simulation.fish[0]?.color,
              relativeSize:simulation.fish[0]?.size/speciesInfo(simulation.fish[0]?.species).size,
              background:settings.background,speed:settings.speed,time,paused,
              daily:daily.count,food:simulation.food.length,
              htmlMenuHidden:getComputedStyle(document.getElementById('app-menu')).display==='none'}
            """, arguments: [:], in: nil, in: .page) { continuation.resume(with: $0) }
        }
        guard let state = raw as? [String: Any] else { throw PondNativeError.invalidResponse }
        return state
    }
    private func snapshot(_ web: WKWebView) async throws -> NSImage {
        try await withCheckedThrowingContinuation { continuation in
            web.takeSnapshot(with: nil) { image, error in
                if let image { continuation.resume(returning: image) }
                else { continuation.resume(throwing: error ?? PondNativeError.invalidResponse) }
            }
        }
    }
}

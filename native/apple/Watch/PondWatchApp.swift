import SwiftUI
import WatchKit
import SpriteKit

@main
struct PondWatchApp: App {
    var body: some Scene { WindowGroup { WatchPondView() } }
}

struct WatchPondView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var scene = WatchPondScene(size: CGSize(width: 208, height: 252))
    @State private var showSettings = false
    private var pond: WatchPond { scene.pond }
    @ObservedObject private var companion = PondSettingsSync.shared
    @AppStorage("feedCount") private var feedCount = 0
    var body: some View {
        SpriteView(scene: scene, isPaused: scenePhase != .active || dimmed || showSettings, preferredFramesPerSecond: reduceMotion ? 20 : 30)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                tapWater(at: CGPoint(x: tap.location.x / scene.size.width, y: tap.location.y / scene.size.height))
            })
            .accessibilityLabel(PondL.text("锦鲤池塘"))
            .accessibilityHint(companion.settings.feedOn ? PondL.text("轻点水面投喂鱼儿") : PondL.text("轻点水面逗鱼"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { tapWater(at: CGPoint(x: 0.5, y: 0.5)) }
        .overlay(alignment: .bottomTrailing) {
            Button { showSettings = true } label: {
                Image(systemName: "gearshape").font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white).frame(width: 34, height: 34)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.2)))
            }.buttonStyle(.plain).padding(.trailing, 12).padding(.bottom, 16)
                .accessibilityLabel(PondL.text("鱼群设置")).accessibilityIdentifier("watch.school.settings")
        }
        .sheet(isPresented: $showSettings, onDismiss: { pond.resetClock() }) { WatchSchoolSettings(scene: scene) }
        .onAppear {
            scene.configure(companion.settings); scene.reduceMotion = reduceMotion
            companion.start()
            #if DEBUG
            if ProcessInfo.processInfo.environment["BICHI_WATCH_SETTINGS"] == "1" { showSettings = true }
            if ProcessInfo.processInfo.environment["BICHI_SELFTEST"] == "1" { smokeTest() }
            if ProcessInfo.processInfo.environment["BICHI_RENDER_SELFTEST"] == "1" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) { renderSmoke() }
            }
            if ProcessInfo.processInfo.environment["BICHI_EFFECTS_SELFTEST"] == "1" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { effectsSmoke() }
            }
            #endif
        }
        .onChange(of: scenePhase) { _, phase in
            pond.resetClock()
            if phase == .active { companion.start() }
        }
        .onChange(of: reduceMotion) { _, value in scene.reduceMotion = value }
        .onReceive(companion.$settings) { value in
            scene.configure(value)
            #if DEBUG
            if ProcessInfo.processInfo.environment["BICHI_COMPANION_SELFTEST"] == "1" {
                DispatchQueue.main.async { interactionSmoke() }
            }
            #endif
        }
    }
    #if DEBUG
    private func saveDebugReport(_ report: [String: Any], name: String) {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.sortedKeys]) { try? data.write(to: folder.appendingPathComponent(name)) }
    }
    private func effectsSmoke() {
        let original = companion.settings, before = feedCount, startingFood = pond.food.count
        var feeding = original; feeding.feedOn = true; scene.configure(feeding)
        tapWater(at: CGPoint(x: 0.46, y: 0.52))
        let fed = feedCount == before + 1 && pond.food.count == startingFood + WatchPond.pelletsPerMeal
        let initial = Dictionary(uniqueKeysWithValues: pond.food.map { ($0.id, $0.point) })
        let initialWaves = scene.activeWaves
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            let drift = pond.food.contains { f in initial[f.id].map { $0 != f.point } ?? false }
            let mealEffects = scene.effectNodeCount
            var teasing = original; teasing.feedOn = false; scene.configure(teasing)
            let count = feedCount, grains = pond.food.count
            tapWater(at: CGPoint(x: pond.fish[0].x, y: pond.fish[0].y))
            let noFood = feedCount == count && pond.food.count == grains && pond.fish[0].flee > 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                saveDebugReport(["feeding":fed,"driftingFood":drift,"teaseWithoutFeeding":noFood,"initialWaves":initialWaves,
                                 "mealEffects":mealEffects,"boundedEffects":scene.effectNodeCount <= 96,"assetsReady":scene.assetsReady,
                                 "renderedFrames":scene.renderedFrames,"measuredFPS":scene.measuredFPS,"eaten":pond.eaten], name:"watch-effects-smoke.json")
                feedCount = before; scene.configure(original)
            }
        }
    }
    private func renderSmoke() {
        let valid = pond.fish.allSatisfy { f in
            let mesh = WatchFishGeometry.grid(f, scale: pond.scale(for: f), center: SIMD2(f.x * pond.width, f.y * pond.height))
            return mesh.count == 34 && mesh.allSatisfy { $0.x.isFinite && $0.y.isFinite }
        }
        let report: [String: Any] = ["assetsReady":scene.assetsReady,"renderedFrames":scene.renderedFrames,
            "measuredFPS":scene.measuredFPS,"validMeshes":valid,"fish":pond.fish.count,
            "sceneWidth":scene.size.width,"sceneHeight":scene.size.height]
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.sortedKeys]) {
            let path = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("watch-render-smoke.json")
            try? FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: path)
        }
    }
    private func interactionSmoke() {
        let before = feedCount, foodBefore = pond.food.count, settings = companion.settings
        tapWater(at: CGPoint(x: pond.fish[0].x, y: pond.fish[0].y))
        let matches = settings.feedOn ? (feedCount == before + 1 && pond.food.count == foodBefore + WatchPond.pelletsPerMeal) :
            (feedCount == before && pond.food.count == foodBefore && pond.fish[0].flee > 0)
        let report: [String: Any] = ["tapMatchesPhoneMode": matches, "feedOn":settings.feedOn,
            "speed":settings.speed, "night":settings.night, "background":settings.background,
            "feedCount":feedCount, "food":pond.food.count]
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.sortedKeys]) {
            let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            try? data.write(to: directory.appendingPathComponent(settings.feedOn ? "watch-settings-on.json" : "watch-settings-off.json"))
        }
    }
    private func smokeTest() {
        let before = feedCount
        let added = pond.tap(at: CGPoint(x: 0.5, y: 0.5), feedOn: true)
        if added { feedCount += 1 }
        let initial = Date()
        pond.resetClock()
        for i in 0...220 { pond.step(initial.addingTimeInterval(Double(i) * 0.05), speed: 1, reduceMotion: false) }
        let bounded = pond.fish.allSatisfy { $0.x.isFinite && $0.y.isFinite && (0...1).contains($0.x) && (0...1).contains($0.y) }
        let beforeTease = feedCount, foodBefore = pond.food.count
        let position = CGPoint(x: pond.fish[0].x, y: pond.fish[0].y)
        let teasing = !pond.tap(at: position, feedOn: false) && pond.food.count == foodBefore && feedCount == beforeTease && pond.fish[0].flee > 0
        let report: [String: Any] = ["fish": pond.fish.count, "feed": feedCount == before + 1,
            "teaseWithoutFeeding": teasing, "settings": ["feedOn":companion.settings.feedOn, "speed":companion.settings.speed, "night":companion.settings.night, "background":companion.settings.background],
            "savedCount": UserDefaults.standard.integer(forKey: "feedCount"), "eaten": pond.eaten, "bounded": bounded]
        if let data = try? JSONSerialization.data(withJSONObject: report, options: .sortedKeys) {
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("apple-smoke.json")
            try? data.write(to: url)
        }
        pond.resetClock()
    }
    #endif
    private func tapWater(at point: CGPoint) {
        if scene.tap(at: point) { feedCount += 1 }
        WKInterfaceDevice.current().play(.click)
    }
}

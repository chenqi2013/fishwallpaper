#if DEBUG
import SwiftUI
import WidgetKit

/// Development-only host for visual QA of the same views used by WidgetKit.
struct WidgetPreviewScreen: View {
    @State private var pond = (try? PondWidgetStore().snapshot()) ?? .init()
    @State private var smallAnimation: PondWidgetAnimation?
    @State private var mediumAnimation: PondWidgetAnimation?
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("LivingFish · 桌面小组件").font(.title2)
            HStack(spacing: 20) {
                PondWidgetContent(pond: pond, compact: true, animation: smallAnimation)
                    .frame(width: 170, height: 170).clipShape(RoundedRectangle(cornerRadius: 23))
                PondWidgetContent(pond: pond, compact: false, animation: mediumAnimation)
                    .frame(width: 360, height: 170).clipShape(RoundedRectangle(cornerRadius: 23))
                if ProcessInfo.processInfo.environment["BICHI_WIDGET_FONT_TEST"] == "1" {
                    PondWidgetContent(pond: .init(fish: Array(pond.fish.prefix(1)), hasPond: true), compact: true)
                        .frame(width: 170, height: 170)
                }

            }
            Text("60 秒游动循环 · 与应用共享鱼群与水景").font(.footnote).foregroundStyle(.secondary)
            Spacer()
        }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(red: 0.88, green: 0.91, blue: 0.86))
            .task {
                let group = Bundle.main.object(forInfoDictionaryKey: "PondAppGroup") as? String
                UserDefaults(suiteName: group)?.set(ProcessInfo.processInfo.environment["BICHI_WIDGET_STATIC"] == "1", forKey: "widgetForceStatic")
                UserDefaults(suiteName: group)?.set(ProcessInfo.processInfo.environment["BICHI_WIDGET_FONT_PROBE"] == "1", forKey: "widgetFontProbe")
                let snapshot = pond.hasPond ? pond : .preview
                pond = snapshot
                smallAnimation = .prepare(pond: snapshot, compact: true, date: Date())
                mediumAnimation = .prepare(pond: snapshot, compact: false, date: Date())
                WidgetCenter.shared.reloadTimelines(ofKind: PondWidgetStore.kind)
            }
    }
}
#endif

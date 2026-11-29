import SwiftUI
import WidgetKit
import CoreText

struct PondEntry: TimelineEntry {
    let date: Date
    let pond: PondWidgetSnapshot
    var animation: PondWidgetAnimation?
}
struct PondProvider: TimelineProvider {
    func placeholder(in context: Context) -> PondEntry { .init(date: Date(), pond: .preview) }
    func getSnapshot(in context: Context, completion: @escaping (PondEntry) -> Void) {
        let now = Date()
        completion(entry(date: now, pond: context.isPreview ? .preview : ((try? PondWidgetStore().snapshot()) ?? .init()), compact: context.family == .systemSmall, animate: !context.isPreview))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PondEntry>) -> Void) {
        let now = Date(), store = PondWidgetStore()
        let compact = context.family == .systemSmall
        let snapshot: PondWidgetSnapshot
        do { snapshot = try store.snapshot(date: now) }
        catch { NSLog("Pond widget snapshot failed: %@", error.localizedDescription); snapshot = .init() }
        #if DEBUG
        NSLog("Pond widget timeline: fish=%d group=%@", snapshot.fish.count, Bundle.main.object(forInfoDictionaryKey: "PondAppGroup") as? String ?? "missing")
        #endif
        let entries = [entry(date: now, pond: snapshot, compact: compact)]
        completion(Timeline(entries: entries, policy: .never))
    }
    private func entry(date: Date, pond: PondWidgetSnapshot, compact: Bool, animate: Bool = true) -> PondEntry {
        var animation: PondWidgetAnimation?
        if animate && pond.hasPond {
            animation = .prepare(pond: pond, compact: compact, date: date)
        }
        #if DEBUG
        if UserDefaults(suiteName: Bundle.main.object(forInfoDictionaryKey: "PondAppGroup") as? String)?.bool(forKey: "widgetForceStatic") == true { animation = nil }
        NSLog("Pond widget render: mode=%@ species=%@", animation == nil ? "static" : "clock-font", pond.fish.prefix(9).map(\.species).joined(separator: ","))
        if let fish = pond.fish.first {
            let face = PondWidgetAnimation.fontName(fish: fish, compact: compact) + "_0"
            NSLog("Pond widget asset: font=%@ available=%d", face, PondWidgetAnimation.register(face))
        }
        #endif
        return .init(date: date, pond: pond, animation: animation)
    }
}
struct PondWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PondEntry
    var body: some View {
        #if DEBUG
        if #available(iOS 17.0, *), UserDefaults(suiteName: Bundle.main.object(forInfoDictionaryKey: "PondAppGroup") as? String)?.bool(forKey: "widgetFontProbe") == true {
            PondWidgetFontProbe().containerBackground(for: .widget) { Color.blue }
        } else {
            content
        }
        #else
        content
        #endif
    }
    @ViewBuilder private var content: some View {
        if #available(iOS 17.0, *) {
            PondWidgetContent(pond: entry.pond, compact: family == .systemSmall, animation: entry.animation)
                .containerBackground(for: .widget) { Color(red: 0.02, green: 0.09, blue: 0.16) }
        } else { PondWidgetContent(pond: entry.pond, compact: family == .systemSmall, animation: entry.animation) }
    }
}
#if DEBUG
private struct PondWidgetFontProbe: View {
    let name = "PondWatch4_s_koi0_0"
    let reference = Date().addingTimeInterval(-60)
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height) / 2
            VStack(spacing: 0) {
                HStack(spacing: 0) { cell("static", s: s, mode: 0); cell("original", s: s, mode: 1) }
                HStack(spacing: 0) { cell("CTFont", s: s, mode: 2); cell("fixed", s: s, mode: 3) }
            }.overlay(alignment: .bottom) { Text(reference, style: .timer).font(.system(size: 9)).foregroundStyle(.yellow) }
        }
    }
    private func cell(_ title: String, s: CGFloat, mode: Int) -> some View {
        let _ = PondWidgetAnimation.register(name)
        let t = mode == 0 ? Text("00") : Text(reference, style: .timer)
        let font = mode == 2 ? Font(CTFontCreateWithName(name as CFString, s, nil)) : .custom(name, size: s)
        return ZStack {
            if mode == 3 {
                t.font(font).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    .frame(width: s * 9, height: s, alignment: .trailing).offset(x: -s * 4)
                    .frame(width: s, height: s).clipped()
            } else {
                t.font(font).frame(width: s * 9, height: s).multilineTextAlignment(.trailing).offset(x: -s * 4)
            }
        }.frame(width: s, height: s).clipped()
            .overlay(alignment: .topLeading) { Text(title).font(.system(size: 8)).foregroundStyle(.white) }
            .border(.white.opacity(0.5))
    }
}
#endif
@main
struct PondWidget: Widget {
    var body: some WidgetConfiguration {
        configuration.contentMarginsDisabled()
    }
    private var configuration: some WidgetConfiguration {
        StaticConfiguration(kind: PondWidgetStore.kind, provider: PondProvider()) { PondWidgetView(entry: $0) }
            .configurationDisplayName("LivingFish")
            .description(PondL.text("把水族馆放在桌面，只看水景与自在游动的鱼儿。"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

import SwiftUI
import WidgetKit

struct PondEntry: TimelineEntry {
    let date: Date
    let pond: PondWidgetSnapshot
}
struct PondProvider: TimelineProvider {
    func placeholder(in context: Context) -> PondEntry { .init(date: Date(), pond: .preview) }
    func getSnapshot(in context: Context, completion: @escaping (PondEntry) -> Void) {
        completion(.init(date: Date(), pond: context.isPreview ? .preview : ((try? PondWidgetStore().snapshot()) ?? .init())))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PondEntry>) -> Void) {
        let now = Date(), store = PondWidgetStore()
        let midnight = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now))!
        let entries = [PondEntry(date: now, pond: (try? store.snapshot(date: now)) ?? .init()),
                       PondEntry(date: midnight, pond: (try? store.snapshot(date: midnight)) ?? .init())]
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(1800))))
    }
}
struct PondWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PondEntry
    var body: some View {
        if #available(iOS 17.0, *) {
            PondWidgetContent(pond: entry.pond, compact: family == .systemSmall, motionTick: Int(entry.date.timeIntervalSince1970 / 1800))
                .containerBackground(for: .widget) { Color(red: 0.96, green: 0.95, blue: 0.9) }
        } else { PondWidgetContent(pond: entry.pond, compact: family == .systemSmall, motionTick: Int(entry.date.timeIntervalSince1970 / 1800)) }
    }
}
@main
struct PondWidget: Widget {
    var body: some WidgetConfiguration {
        configuration.contentMarginsDisabled()
    }
    private var configuration: some WidgetConfiguration {
        StaticConfiguration(kind: PondWidgetStore.kind, provider: PondProvider()) { PondWidgetView(entry: $0) }
            .configurationDisplayName("Aqualume")
            .description("把水族馆放在桌面，欣赏游鱼，轻点投喂。")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

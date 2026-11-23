import AppIntents
import WidgetKit

@available(iOS 17.0, *)
struct FeedPondIntent: AppIntent {
    static var title: LocalizedStringResource = "投喂锦鲤"
    static var description = IntentDescription("在桌面投喂一次，并同步到池塘的今日记录。")
    static var openAppWhenRun = false
    func perform() async throws -> some IntentResult {
        try PondWidgetStore().feed()
        WidgetCenter.shared.reloadTimelines(ofKind: PondWidgetStore.kind)
        return .result()
    }
}

@available(iOS 17.0, *)
struct StirPondIntent: AppIntent {
    static var title: LocalizedStringResource = "逗锦鲤"
    static var description = IntentDescription("让桌面锦鲤短暂游动，不增加投喂次数。")
    static var openAppWhenRun = false
    func perform() async throws -> some IntentResult {
        try PondWidgetStore().stir()
        WidgetCenter.shared.reloadTimelines(ofKind: PondWidgetStore.kind)
        return .result()
    }
}

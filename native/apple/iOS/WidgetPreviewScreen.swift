#if DEBUG
import SwiftUI
import Combine

/// Development-only host for visual QA of the same views used by WidgetKit.
struct WidgetPreviewScreen: View {
    @State private var pond = (try? PondWidgetStore().snapshot()) ?? .init()
    private let clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Aqualume · 桌面小组件").font(.title2)
            PondWidgetContent(pond: pond, compact: true)
                .frame(width: 170, height: 170).clipShape(RoundedRectangle(cornerRadius: 23))
            PondWidgetContent(pond: pond, compact: false)
                .frame(height: 170).clipShape(RoundedRectangle(cornerRadius: 23))
            Text("组件与应用共享锦鲤和今日投喂记录").font(.footnote).foregroundStyle(.secondary)
            Spacer()
        }.padding(20).background(Color(red: 0.88, green: 0.91, blue: 0.86))
            .onReceive(clock) { _ in pond = (try? PondWidgetStore().snapshot()) ?? .init() }
    }
}
#endif

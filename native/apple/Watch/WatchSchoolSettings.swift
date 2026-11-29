import SwiftUI
import ImageIO

struct WatchSchoolSettings: View {
    @ObservedObject var scene: WatchPondScene
    @Environment(\.dismiss) private var dismiss
    @State private var plans: [WatchFishPlan] = []
    @State private var error: String?
    @State private var discard = false
    @State private var original: [WatchFishPlan] = []
    private var total: Int { plans.reduce(0) { $0 + $1.count } }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(PondL.text("共 {0} / {1} 条", total, WatchSchoolStore.limit)).foregroundStyle(total > WatchSchoolStore.limit ? .red : .secondary)
                            Spacer()
                            Button(action: save) { Image(systemName: "checkmark").foregroundStyle(.cyan).frame(width: 32, height: 30) }
                                .buttonStyle(.plain).disabled(total > WatchSchoolStore.limit || plans.isEmpty)
                                .accessibilityLabel(PondL.text("保存鱼群"))
                        }
                        Text(PondL.text("选择品种编辑，点 ✓ 保存到手表。")).font(.caption2).foregroundStyle(.secondary)
                    }
                }
                ForEach($plans) { $plan in
                    if let info = scene.speciesCatalog.first(where: { $0.id == plan.id }) {
                        NavigationLink {
                            WatchSpeciesEditor(info: info, plan: $plan)
                        } label: {
                            HStack {
                                WatchSpeciesPreview(info: info, color: plan.color).frame(width: 44, height: 28)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(PondL.text(info.name)).font(.body)
                                    Text(PondL.text("{0} 条 · {1}%", plan.count, Int((plan.size * 100).rounded())))
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                Section {
                    Button(PondL.text("保存鱼群"), action: save).disabled(total > WatchSchoolStore.limit || plans.isEmpty)
                        .tint(.cyan)
                        .accessibilityIdentifier("watch.school.save")
                    Button(PondL.text("取消"), role: .cancel) {
                        if plans != original { discard = true } else { dismiss() }
                    }
                } footer: {
                    Text(total > WatchSchoolStore.limit ? PondL.text("鱼群超过容量，请减少数量。") : total == 0 ? PondL.text("保存后将清空手表鱼群。") : PondL.text("数量设为 0 可移出该品种。"))
                }
            }
            .navigationTitle(PondL.text("鱼群设置"))
            .interactiveDismissDisabled(plans != original)
            .onAppear { if plans.isEmpty { plans = scene.pond.schoolPlans(catalog: scene.speciesCatalog); original = plans } }
            .alert(PondL.text("无法保存"), isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button(PondL.text("好"), role: .cancel) { error = nil }
            } message: { Text(error ?? "") }
            .confirmationDialog(PondL.text("放弃未保存的修改？"), isPresented: $discard, titleVisibility: .visible) {
                Button(PondL.text("放弃修改"), role: .destructive) { dismiss() }
            }
        }.interactiveDismissDisabled(plans != original)
    }
    private func save() {
        do { try scene.saveSchool(plans); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}

private struct WatchSpeciesEditor: View {
    let info: WatchSpecies
    @Binding var plan: WatchFishPlan
    var body: some View {
        List {
            WatchSpeciesPreview(info: info, color: plan.color).frame(height: 52)
            HStack {
                Button { plan.count = max(0, plan.count - 1) } label: { Image(systemName: "minus") }
                    .buttonStyle(.bordered).disabled(plan.count == 0).accessibilityLabel(PondL.text("减少数量"))
                Spacer(minLength: 4)
                Text(PondL.text("{0} 条", plan.count)).monospacedDigit()
                Spacer(minLength: 4)
                Button { plan.count = min(WatchSchoolStore.limit, plan.count + 1) } label: { Image(systemName: "plus") }
                    .buttonStyle(.bordered).disabled(plan.count == WatchSchoolStore.limit).accessibilityLabel(PondL.text("增加数量"))
            }
            Section {
                Text(PondL.text("大小 {0}%", Int((plan.size * 100).rounded()))).monospacedDigit()
                Slider(value: Binding(get: { plan.size }, set: { plan.size = $0; plan.resize = true }), in: 0.5...5, step: 0.05)
                    .accessibilityLabel(PondL.text("鱼儿大小"))
                Button(PondL.text("恢复 100%")) { plan.size = 1; plan.resize = true }
            } footer: { Text(PondL.text("可调 50%–500%，100% 为默认体型。")) }
            NavigationLink {
                WatchFishColorEditor(info: info, plan: $plan)
            } label: {
                HStack {
                    Text(PondL.text("颜色"))
                    Spacer()
                    Circle().fill(Color(watchHex: plan.color ?? info.base)).frame(width: 18, height: 18)
                }
            }
            Button(PondL.text("恢复原色")) { plan.color = nil; plan.recolor = true }
        }.navigationTitle(PondL.text(info.name))
    }
}

private struct WatchFishColorEditor: View {
    let info: WatchSpecies
    @Binding var plan: WatchFishPlan
    private let colors = ["#e9795b", "#e6b65a", "#a6d9b5", "#64c6d1", "#457bdd", "#9b8bda", "#e5a9bf", "#e5edf1", "#394c5c"]
    @State private var hsv = [0.0, 0.0, 1.0]
    var body: some View {
        List {
            WatchSpeciesPreview(info: info, color: plan.color).frame(height: 52)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3)) {
                ForEach(colors, id: \.self) { color in
                    Button {
                        hsv = WatchFishColor.hsv(color); apply()
                    } label: {
                        Circle().fill(Color(watchHex: color)).frame(width: 30, height: 30)
                            .overlay(Circle().stroke(.white.opacity(plan.color == color ? 1 : 0.2), lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityLabel(PondL.text("颜色 {0}", color))
                }
            }
            ForEach(0..<3, id: \.self) { index in
                VStack(alignment: .leading) {
                    Text([PondL.text("色相"), PondL.text("饱和度"), PondL.text("明度")][index]).font(.caption)
                    Slider(value: Binding(get: { hsv[index] }, set: { hsv[index] = $0; apply() }), in: 0...1, step: 0.01)
                        .accessibilityLabel([PondL.text("色相"), PondL.text("饱和度"), PondL.text("明度")][index])
                }
            }
            Button(PondL.text("恢复原色")) { plan.color = nil; plan.recolor = true; hsv = WatchFishColor.hsv(info.base) }
        }.navigationTitle(PondL.text("颜色"))
            .onAppear { hsv = WatchFishColor.hsv(plan.color ?? info.base) }
    }
    private func apply() { plan.color = WatchFishColor.hex(hsv); plan.recolor = true }
}

private struct WatchSpeciesPreview: View {
    let info: WatchSpecies
    let color: String?
    var body: some View {
        if let url = Bundle.main.url(forResource: info.texture, withExtension: nil, subdirectory: "watch-fish"),
           let source = CGImageSourceCreateWithURL(url as CFURL, nil), let bitmap = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            let image = Image(decorative: bitmap, scale: 1)
            image.resizable().scaledToFit().overlay {
                if let color { image.resizable().renderingMode(.template).scaledToFit().foregroundStyle(Color(watchHex: color).opacity(0.65)) }
            }.accessibilityHidden(true)
        }
    }
}
private extension Color {
    init(watchHex: String) {
        let (r,g,b) = WatchFishColor.rgb(watchHex)
        self.init(red: r, green: g, blue: b)
    }
}

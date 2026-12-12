import SwiftUI
#if os(macOS)
import AppKit
typealias PondNativeImage = NSImage
#else
import UIKit
typealias PondNativeImage = UIImage
#endif

@MainActor
protocol PondNativeRequesting: AnyObject {
    func nativeRequest(_ command: String, payload: [String: Any], completion: @escaping (Result<String, Error>) -> Void)
}

struct PondNativeSettings: Codable, Equatable {
    var background: String
    var feedOn: Bool
    var jumpOn: Bool
    var soundOn: Bool
    var speed: Double
    var quality: String
    var volume: Double
    var waterType: String
    var waterVol: Double
    var music: String
    var musicVol: Double
    var sfx: Bool
}

struct PondNativeSpecies: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    var count: Int
    var size: Double
    var color: String?
    let base: String
    let defaultSize: Double
    let defaultCount: Int
    var preview: String
    let naturalPreview: String
    var resize = false
    var recolor = false
    // Edit flags belong to the draft, never the saved scene snapshot.
    enum CodingKeys: String, CodingKey { case id, name, count, size, color, base, defaultSize, defaultCount, preview, naturalPreview }
    var image: PondNativeImage? {
        guard let encoded = preview.split(separator: ",").last, let data = Data(base64Encoded: String(encoded)) else { return nil }
        return PondNativeImage(data: data)
    }
    var plan: [String: Any] {
        ["species": id, "count": count, "size": size, "color": color as Any? ?? NSNull(), "resize": resize, "recolor": recolor]
    }
}

struct PondNativeChoice: Decodable, Identifiable {
    let id: String
    let name: String
    var category: String?
}

private struct PondNativeSnapshot: Decodable {
    let settings: PondNativeSettings
    let fishCount: Int
    var maxFish: Int?
    var species: [PondNativeSpecies]?
    var themes: [PondNativeChoice]?
    var waterPresets: [PondNativeChoice]?
    var musicPresets: [PondNativeChoice]?
}

enum PondNativeError: LocalizedError {
    case invalidResponse
    var errorDescription: String? { PondL.text("暂时无法读取池塘数据，请重试。") }
}

enum PondNativePanel: String, Identifiable {
    case fish, settings
    var id: String { rawValue }
    var title: String { self == .fish ? PondL.text("我的鱼群") : PondL.text("设置") }
}

@MainActor
final class PondNativeModel: ObservableObject {
    weak var controller: (any PondNativeRequesting)?
    @Published var settings: PondNativeSettings?
    @Published var species: [PondNativeSpecies] = []
    @Published var themes: [PondNativeChoice] = []
    @Published var waterPresets: [PondNativeChoice] = []
    @Published var musicPresets: [PondNativeChoice] = []
    @Published var maxFish = 90
    @Published var error: String?
    @Published var saving = false
    private var revision = 0
    private var settingsDirty = false
    private var pending: Task<Void, Never>?

    private func request(_ command: String, payload: [String: Any] = [:], completion: @escaping (Result<PondNativeSnapshot, Error>) -> Void) {
        guard let controller else { completion(.failure(PondNativeError.invalidResponse)); return }
        controller.nativeRequest(command, payload: payload) { result in
            completion(result.flatMap { raw in
                Result { try JSONDecoder().decode(PondNativeSnapshot.self, from: Data(raw.utf8)) }
            })
        }
    }
    private func accept(_ snapshot: PondNativeSnapshot) {
        settings = snapshot.settings
        if let rows = snapshot.species { species = rows }
        if let rows = snapshot.themes { themes = rows }
        if let rows = snapshot.waterPresets { waterPresets = rows }
        if let rows = snapshot.musicPresets { musicPresets = rows }
        if let limit = snapshot.maxFish { maxFish = limit }
    }
    func reload() {
        let current = revision
        request("snapshot") { [weak self] result in
            guard let self, current == self.revision else { return }
            switch result {
            case .success(let snapshot): self.accept(snapshot)
            case .failure(let failure): self.error = failure.localizedDescription
            }
        }
    }
    func setPanelOpen(_ open: Bool) {
        // Flush pending controls before closing so immediate backgrounding cannot lose edits.
        if !open { flushSettings() }
        request("panel", payload: ["open": open]) { _ in }
    }
    func binding<Value>(_ path: WritableKeyPath<PondNativeSettings, Value>) -> Binding<Value> {
        Binding(get: { self.settings![keyPath: path] }, set: { value in
            self.settings?[keyPath: path] = value
            self.settingsDirty = true
            self.revision += 1
            self.pending?.cancel()
            self.pending = Task {
                try? await Task.sleep(nanoseconds: 150_000_000)
                guard !Task.isCancelled else { return }
                self.flushSettings()
            }
        })
    }
    func flushSettings() {
        pending?.cancel(); pending = nil
        guard settingsDirty, let settings, let data = try? JSONEncoder().encode(settings),
              let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        settingsDirty = false
        let current = revision
        request("settings", payload: payload) { [weak self] result in
            guard let self, current == self.revision else { return }
            switch result {
            case .success(let snapshot): self.accept(snapshot)
            case .failure(let failure): self.error = failure.localizedDescription; self.reload()
            }
        }
    }
    func preview(species: String, color: String?) async throws -> String {
        guard let controller else { throw PondNativeError.invalidResponse }
        return try await withCheckedThrowingContinuation { continuation in
            controller.nativeRequest("preview", payload: ["species": species, "color": color as Any? ?? NSNull()]) { result in
                continuation.resume(with: result.flatMap { raw in
                    Result {
                        let response = try JSONDecoder().decode([String: String].self, from: Data(raw.utf8))
                        guard let preview = response["preview"] else { throw PondNativeError.invalidResponse }
                        return preview
                    }
                })
            }
        }
    }
    func saveSchool(_ rows: [PondNativeSpecies], completion: @escaping () -> Void) {
        saving = true
        request("school", payload: ["plans": rows.map(\.plan)]) { [weak self] result in
            guard let self else { return }
            self.saving = false
            switch result {
            case .success(let snapshot): self.accept(snapshot); completion()
            case .failure(let failure): self.error = failure.localizedDescription
            }
        }
    }
}

/// A centered native dialog leaves the pond visible around all four edges.
struct PondNativeDialog: View {
    @ObservedObject var model: PondNativeModel
    let panel: PondNativePanel
    let close: () -> Void
    var extraSettings: AnyView? = nil
    @State private var closeRequest = 0
    private let background = Color(red: 0.045, green: 0.095, blue: 0.16)
    private func requestClose() {
        guard !model.saving else { return }
        if panel == .fish { closeRequest += 1 } else { close() }
    }
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.42).ignoresSafeArea()
                    .contentShape(Rectangle()).onTapGesture { requestClose() }
                    .accessibilityLabel(PondL.text("关闭弹窗"))
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Image(systemName: panel == .fish ? "fish" : "gearshape")
                            .font(.title3).foregroundStyle(.cyan)
                        Text(panel.title).font(.title3.weight(.semibold))
                        Spacer()
                        Button(action: requestClose) {
                            Image(systemName: "xmark").font(.system(size: 16, weight: .semibold))
                                .frame(width: 40, height: 40)
                                .background(.white.opacity(0.06), in: Circle())
                        }.buttonStyle(.plain).accessibilityLabel(PondL.text("关闭"))
                            .disabled(model.saving)
                            .keyboardShortcut(.cancelAction)
                    }.padding(.horizontal, 20).padding(.vertical, 8)
                    Divider().overlay(.white.opacity(0.07))
                    if model.settings == nil {
                        VStack(spacing: 20) {
                            ProgressView(PondL.text("正在读取池塘…"))
                            Button(PondL.text("重新加载")) { model.reload() }
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if panel == .fish {
                        PondNativeFishPage(model: model, closeRequest: closeRequest, close: close)
                    } else {
                        PondNativeSettingsPage(model: model, extraSettings: extraSettings)
                            .scrollContentBackground(.hidden)
                    }
                }
                .frame(width: max(0, min(900, geometry.size.width - 32)),
                       height: max(0, min(540, geometry.size.height - 28)))
                .background(background, in: RoundedRectangle(cornerRadius: 24))
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(.white.opacity(0.14)))
                .shadow(color: .black.opacity(0.4), radius: 32, y: 12)
                .accessibilityAddTraits(.isModal)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .tint(Color(red: 0.40, green: 0.82, blue: 0.88))
        .preferredColorScheme(.dark)
        .alert(PondL.text("操作未完成"), isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
            Button(PondL.text("好"), role: .cancel) { model.error = nil }
        } message: { Text(model.error ?? "") }
    }
}

private struct PondNativeFishPage: View {
    @ObservedObject var model: PondNativeModel
    let closeRequest: Int
    let close: () -> Void
    @State private var rows: [PondNativeSpecies] = []
    @State private var original: [PondNativeSpecies] = []
    @State private var selectedID: String?
    @State private var discard = false
    @State private var restore = false
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
    private var total: Int { rows.reduce(0) { $0 + $1.count } }
    private var dirty: Bool { rows != original }
    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                HStack(alignment: .top, spacing: 16) {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(rows) { row in
                                Button { selectedID = row.id } label: {
                                    VStack(spacing: 4) {
                                        if let image = row.image {
                                            Image(pondImage: image).resizable().scaledToFit()
                                                .frame(height: 46).accessibilityHidden(true)
                                        }
                                        Text(row.name).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                                        Text(PondL.text("{0} 条", row.count)).font(.caption).foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(selectedID == row.id ? Color.cyan.opacity(0.12) : .white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(selectedID == row.id ? .cyan.opacity(0.8) : .white.opacity(0.07)))
                                }.buttonStyle(.plain)
                                    .accessibilityLabel(PondL.text("{0}，{1} 条", row.name, row.count))
                                    .accessibilityIdentifier("pond.native.species." + row.id)
                                    .accessibilityAddTraits(selectedID == row.id ? .isSelected : [])
                            }
                        }.padding(2)
                    }
                    .frame(width: selectedID == nil ? geometry.size.width : max(0, geometry.size.width - 16) * 0.58)
                    if let index = rows.firstIndex(where: { $0.id == selectedID }) {
                        ScrollView {
                            PondNativeFishEditor(row: $rows[index], model: model)
                        }
                        .frame(width: max(0, geometry.size.width - 16) * 0.42)
                        .id(selectedID)
                    }
                }
            }.padding(.horizontal, 18).padding(.top, 12)
            Divider().padding(.top, 12)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(PondL.text("共 {0} / {1} 条", total, model.maxFish)).font(.subheadline.monospacedDigit())
                        .foregroundStyle(total > model.maxFish ? .red : .primary)
                    Text(total > model.maxFish ? PondL.text("超过容量，请减少数量") : total == 0 ? PondL.text("保存后清空鱼群") : selectedID == nil ? PondL.text("选择一种鱼，调整数量、大小和颜色") : PondL.text("修改后点击保存生效"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button(PondL.text("恢复默认")) { restore = true }.buttonStyle(.bordered)
                Button { model.saveSchool(rows, completion: close) } label: {
                    if model.saving { ProgressView() } else { Text(PondL.text("保存")).fontWeight(.semibold) }
                }.buttonStyle(.borderedProminent)
                    .disabled(total > model.maxFish || model.saving || rows.isEmpty)
                    .accessibilityIdentifier("pond.native.fish.save")
            }.padding(.horizontal, 20).padding(.vertical, 12)
        }
        .accessibilityIdentifier("pond.native.fish")
        .onAppear {
            if rows.isEmpty { rows = model.species; original = rows }
            #if DEBUG
            if let id = ProcessInfo.processInfo.environment["BICHI_NATIVE_SPECIES"], let index = rows.firstIndex(where: { $0.id == id }) {
                selectedID = id
                if let color = ProcessInfo.processInfo.environment["BICHI_NATIVE_COLOR"] {
                    rows[index].color = color; rows[index].recolor = true
                }
            }
            #endif
        }
        .onChange(of: closeRequest) { _ in if dirty { discard = true } else { close() } }
        .disabled(model.saving)
        .confirmationDialog(PondL.text("放弃未保存的鱼群修改？"), isPresented: $discard, titleVisibility: .visible) {
            Button(PondL.text("放弃修改"), role: .destructive, action: close)
        }
        .confirmationDialog(PondL.text("恢复每种鱼的默认数量、100% 大小和原色？保存后生效。"), isPresented: $restore, titleVisibility: .visible) {
            Button(PondL.text("恢复默认"), role: .destructive) {
                for index in rows.indices {
                    rows[index].count = rows[index].defaultCount
                    rows[index].size = 1
                    rows[index].color = nil
                    rows[index].preview = rows[index].naturalPreview
                    rows[index].resize = true; rows[index].recolor = true
                }
            }
        }
    }
}

// A stepped SwiftUI slider draws dense automatic tick marks on newer macOS.
// Quantize the value ourselves there, keeping the native track and keyboard control.
private struct PondNativeSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var body: some View {
        #if os(macOS)
        Slider(value: Binding(get: { value }, set: { proposed in
            let rounded = range.lowerBound + ((proposed - range.lowerBound) / step).rounded() * step
            value = min(range.upperBound, max(range.lowerBound, rounded))
        }), in: range)
        #else
        Slider(value: $value, in: range, step: step)
        #endif
    }
}

private struct PondNativeFishEditor: View {
    @Binding var row: PondNativeSpecies
    @ObservedObject var model: PondNativeModel
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(row.name).font(.headline)
                Spacer()
                if let image = row.image {
                    Image(pondImage: image).resizable().scaledToFit().frame(width: 64, height: 32).accessibilityHidden(true)
                }
            }
            Divider()
            Stepper(value: $row.count, in: 0...model.maxFish) {
                Text(PondL.text("数量  {0}", row.count)).font(.subheadline).monospacedDigit()
            }.accessibilityLabel(PondL.text("{0}数量", row.name))
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(PondL.text("大小")).font(.subheadline)
                    Spacer()
                    Text("\(Int((row.size * 100).rounded()))%").font(.subheadline.monospacedDigit())
                }
                PondNativeSlider(value: Binding(get: { row.size }, set: { row.size = $0; row.resize = true }), range: 0.5...5, step: 0.01)
                    .accessibilityLabel(PondL.text("{0}大小", row.name))
                    .accessibilityIdentifier("pond.native.fish.size")
                HStack {
                    Text("50%")
                    Spacer()
                    Button("100%") { row.size = 1; row.resize = true }.buttonStyle(.plain).foregroundStyle(.cyan)
                    Spacer()
                    Text("500%")
                }.font(.caption).foregroundStyle(.secondary)
            }
            ColorPicker(PondL.text("颜色"), selection: Binding(get: { Color(pondHex: row.color ?? row.base) }, set: {
                row.color = $0.pondHex; row.recolor = true
            }), supportsOpacity: false).font(.subheadline).accessibilityLabel(PondL.text("{0}颜色", row.name))
            Button { row.color = nil; row.recolor = true } label: {
                Label(PondL.text("恢复原色"), systemImage: "arrow.counterclockwise")
            }.buttonStyle(.bordered).font(.subheadline)
            Text(PondL.text("100% 为该品种的默认体型，数量设为 0 可移出该品种。"))
                .font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
            .accessibilityIdentifier("pond.native.fish.editor")
            .task(id: row.color) {
                guard row.recolor else { return }
                let species = row.id, color = row.color
                if color == nil { row.preview = row.naturalPreview; return }
                do {
                    try await Task.sleep(nanoseconds: 80_000_000)
                    let preview = try await model.preview(species: species, color: color)
                    guard !Task.isCancelled, row.id == species, row.color == color else { return }
                    row.preview = preview
                } catch {
                    if !Task.isCancelled { model.error = error.localizedDescription }
                }
            }
    }
}

private struct PondNativeSettingsPage: View {
    @ObservedObject var model: PondNativeModel
    var extraSettings: AnyView? = nil
    var body: some View {
        Form {
            if let extraSettings {
                Section(PondL.text("桌面与壁纸")) { extraSettings }
                    .listRowBackground(Color.clear)
            }
            Section(PondL.text("互动")) {
                Toggle(isOn: model.binding(\.feedOn)) { Label(PondL.text("投喂"), systemImage: "hand.tap") }
                    .accessibilityIdentifier("pond.native.feeding")
                Toggle(isOn: model.binding(\.jumpOn)) { Label(PondL.text("双击鱼跃"), systemImage: "fish") }
                Toggle(isOn: model.binding(\.soundOn)) { Label(PondL.text("声音"), systemImage: "speaker.wave.2") }
                    .accessibilityIdentifier("pond.native.sound")
            }.listRowBackground(Color.clear)
            Section(PondL.text("水景背景")) {
                PondNativeBackgroundPicker(model: model)
            }.listRowBackground(Color.clear)
            Section(PondL.text("画面")) {
                slider(PondL.text("游动速度"), path: \.speed, range: 0.3...2, step: 0.1, percent: false)
                Picker(PondL.text("画面品质"), selection: model.binding(\.quality)) {
                    Text(PondL.text("细腻 · 60 帧")).tag("high")
                    Text(PondL.text("节能 · 30 帧")).tag("eco")
                }
            }.listRowBackground(Color.clear)
            Section {
                slider(PondL.text("总音量"), path: \.volume)
                Picker(PondL.text("水声"), selection: model.binding(\.waterType)) {
                    ForEach(model.waterPresets) { Text($0.name).tag($0.id) }
                }
                slider(PondL.text("水声音量"), path: \.waterVol)
                Picker(PondL.text("禅意音乐"), selection: model.binding(\.music)) {
                    ForEach(model.musicPresets) { Text($0.name).tag($0.id) }
                }
                slider(PondL.text("音乐音量"), path: \.musicVol)
                Toggle(PondL.text("互动水声"), isOn: model.binding(\.sfx))
            } header: { Text(PondL.text("声音调节")) } footer: { Text(PondL.text("开启上方声音开关后，可试听水声、音乐与互动音效。")) }
                .listRowBackground(Color.clear)
        }.scrollContentBackground(.hidden)
            #if os(macOS)
            .formStyle(.grouped)
            #endif
            .pickerStyle(.menu).accessibilityIdentifier("pond.native.settings")
    }
    private func slider(_ name: String, path: WritableKeyPath<PondNativeSettings, Double>, range: ClosedRange<Double> = 0...1, step: Double = 0.05, percent: Bool = true) -> some View {
        VStack(alignment: .leading) {
            HStack {
                Text(name)
                Spacer()
                if let value = model.settings?[keyPath: path] {
                    Text(percent ? "\(Int((value * 100).rounded()))%" : String(format: "%.1f×", value))
                        .monospacedDigit().foregroundStyle(.secondary)
                }
            }
            PondNativeSlider(value: model.binding(path), range: range, step: step).accessibilityLabel(name)
        }.padding(.vertical, 4)
    }
}

private struct PondNativeBackgroundPicker: View {
    @ObservedObject var model: PondNativeModel
    @State private var category = "ocean"
    private let columns = [GridItem(.adaptive(minimum: 130), spacing: 12)]
    var body: some View {
        VStack(spacing: 16) {
            Picker(PondL.text("水景分类"), selection: $category) {
                Text(PondL.text("池塘")).tag("pond")
                Text(PondL.text("海底")).tag("ocean")
                Text(PondL.text("鱼缸")).tag("aquarium")
            }.pickerStyle(.segmented)
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(model.themes.filter { $0.category == category }) { theme in
                    Button {
                        model.binding(\.background).wrappedValue = theme.id
                    } label: {
                        VStack(alignment: .leading, spacing: 7) {
                            backgroundImage(theme.id)
                                .resizable().scaledToFill().frame(height: 86).clipped()
                                .overlay(alignment: .topTrailing) {
                                    if model.settings?.background == theme.id {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, .teal).padding(6)
                                    }
                                }
                            Text(theme.name).font(.caption).foregroundStyle(.primary).padding(.horizontal, 8).padding(.bottom, 8)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(model.settings?.background == theme.id ? Color.teal : .clear, lineWidth: 2))
                    }.buttonStyle(.plain)
                        .accessibilityLabel(theme.name)
                        .accessibilityAddTraits(model.settings?.background == theme.id ? .isSelected : [])
                }
            }
        }
        .padding(.vertical, 6)
        .onAppear { category = model.themes.first { $0.id == model.settings?.background }?.category ?? "ocean" }
    }
    private func backgroundImage(_ id: String) -> Image {
        #if os(macOS)
        let relative = id == "lotus" ? "assets/pond.jpg" : "assets/backgrounds/thumbs/\(id).jpg"
        if let root = Bundle.main.resourceURL, let image = NSImage(contentsOf: root.appendingPathComponent(relative)) {
            return Image(nsImage: image)
        }
        return Image(systemName: "photo")
        #else
        return Image(id == "lotus" ? "PondBackground" : "Backdrop-" + id)
        #endif
    }
}

private extension Image {
    init(pondImage: PondNativeImage) {
        #if os(macOS)
        self.init(nsImage: pondImage)
        #else
        self.init(uiImage: pondImage)
        #endif
    }
}

private extension Color {
    init(pondHex: String) {
        let value = UInt64(pondHex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0x57B8C8
        self.init(red: Double((value >> 16) & 255) / 255, green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255)
    }
    var pondHex: String {
        #if os(macOS)
        guard let color = NSColor(self).usingColorSpace(.sRGB) else { return "#57b8c8" }
        let red = color.redComponent, green = color.greenComponent, blue = color.blueComponent
        #else
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(self).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        #endif
        return String(format: "#%02x%02x%02x", Int((red * 255).rounded()), Int((green * 255).rounded()), Int((blue * 255).rounded()))
    }
}

import SwiftUI
import WidgetKit

struct PondWidgetContent: View {
    let pond: PondWidgetSnapshot
    let compact: Bool
    var animation: PondWidgetAnimation?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        PondWidgetSchool(pond: pond, compact: compact, animation: animation,
                         animates: animation != nil && !reduceMotion && !dimmed)
        .widgetURL(URL(string: "bichipond://pond"))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(PondL.text("水族馆，{0}条鱼", pond.fish.count))
        .accessibilityHint(PondL.text("轻点打开LivingFish"))
    }
}

private struct PondWidgetBackdrop: View {
    let pond: PondWidgetSnapshot
    let size: CGSize
    var body: some View {
        ZStack {
            Image(pond.background == "lotus" ? "PondBackground" : "Backdrop-\(pond.background)")
                .resizable().aspectRatio(fullTank ? size.width / size.height : nil, contentMode: .fill)
                .frame(width: size.width, height: size.height).clipped()
            if pond.night { Color(red: 0.01, green: 0.06, blue: 0.18).opacity(0.65) }
        }.frame(width: size.width, height: size.height)
    }
    private var fullTank: Bool {
        ["glassgarden", "reefroom", "foresttank", "neontank", "rocktank", "paludarium", "pagodatank", "redplanttank", "rivertank", "terracetank", "amazon", "aquascape", "dutch", "bonsai", "dragonstone", "pearl", "shipwreck", "crystal", "pottery", "seashell"].contains(pond.background)
    }
}

/// Bryce Bostwick's opaque-frame stacks, with an always-visible base frame.
/// MIT attribution is bundled in WidgetAnimation/WidgetAnimation-LICENSE.txt.
private struct PondWidgetSchool: View {
    let pond: PondWidgetSnapshot
    private var fish: [WidgetFish] { Array(pond.fish.prefix(compact ? 6 : 9)) }
    let compact: Bool
    let animation: PondWidgetAnimation?
    let animates: Bool
    var body: some View {
        GeometryReader { geo in
            let size = max(geo.size.width, geo.size.height)
            let reference = animation?.referenceDate ?? Date()
            ZStack {
                if animates {
                    ZStack {
                        frame(0, reference: reference, size: size, canvas: geo.size)
                        ForEach(1..<8, id: \.self) { lane in
                            frame(lane, reference: reference, size: size, canvas: geo.size)
                                .mask { blink(lane, reference: reference, size: size) }
                        }
                    }
                    ZStack {
                        ForEach(8..<16, id: \.self) { lane in
                            frame(lane, reference: reference, size: size, canvas: geo.size)
                                .mask { blink(lane, reference: reference, size: size) }
                        }
                    }.mask { blink(-8, reference: reference, size: size) }
                } else {
                    PondWidgetBackdrop(pond: pond, size: geo.size)
                    ForEach(Array(fish.enumerated()), id: \.element.id) { index, fish in
                        let phase = Int(PondWidgetAnimation.phase(index: index, seed: fish.seed, count: self.fish.count) * 8)
                        sprite(Text(String(format: "%02d", phase / 16 * 2 % 60)), fish: fish, lane: phase % 16, size: size)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height).clipped()
        }
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .accessibilityHidden(true)
    }
    private func frame(_ lane: Int, reference: Date, size: CGFloat, canvas: CGSize) -> some View {
        ZStack {
            PondWidgetBackdrop(pond: pond, size: canvas)
            ForEach(Array(fish.enumerated()), id: \.element.id) { index, fish in
                let phase = Int(PondWidgetAnimation.phase(index: index, seed: fish.seed, count: self.fish.count) * 8)
                let shifted = lane + phase
                let date = reference.addingTimeInterval(1 + Double(lane) / 8 - Double(shifted / 16) * 2)
                sprite(Text(date, style: .timer), fish: fish, lane: shifted % 16, size: size)
            }
        }.frame(width: canvas.width, height: canvas.height).clipped()
    }
    private func sprite(_ text: Text, fish: WidgetFish, lane: Int, size: CGFloat) -> some View {
        let hex = fish.color ?? "#ffffff"
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0xe37923
        let color = Color(red: Double((value >> 16) & 255) / 255,
                          green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255)
        let scale = min(compact ? 1.1 : 1.0, max(0.45, fish.size.isFinite ? fish.size : 1))
        let face = "\(PondWidgetAnimation.fontName(fish: fish, compact: compact))_\(lane)"
        return glyph(text, font: face, size: size, timed: animates)
            .overlay {
                if fish.color != nil {
                    color.opacity(0.65).mask { glyph(text, font: face, size: size, timed: animates) }
                }
            }.scaleEffect(scale)
    }
    private func blink(_ lane: Int, reference: Date, size: CGFloat) -> some View {
        glyph(Text(reference.addingTimeInterval(Double(lane) / 8), style: .timer),
              font: PondWidgetAnimation.shutter, size: size)
            .foregroundStyle(.white)
    }
    private func glyph(_ text: Text, font: String, size: CGFloat, timed: Bool = true) -> some View {
        let _ = PondWidgetAnimation.register(font)
        return ZStack {
            if timed {
                // Timer text is flexible in WidgetKit. Giving it an intrinsic fixed size
                // clips the changing glyph out of the widget, even though app previews work.
                text.font(.custom(font, size: size))
                    .frame(width: size * 9, height: size)
                    .multilineTextAlignment(.trailing)
                    .offset(x: -size * 4)
            } else {
                text.font(.custom(font, fixedSize: size))
                    .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    .frame(width: size * 9, height: size, alignment: .trailing)
                    .offset(x: -size * 4)
            }
        }.frame(width: size, height: size).clipped()
    }
}

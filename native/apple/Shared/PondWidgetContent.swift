import SwiftUI
import WidgetKit

struct PondWidgetContent: View {
    let pond: PondWidgetSnapshot
    let compact: Bool
    var motionTick: Int = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed
    private var motionStep: Int { pond.motionRevision &+ motionTick }
    private var weather: String {
        if pond.night { return "月下观鱼" }
        return ["sunny":"晴日观鱼", "cloudy":"云下闲游", "rain":"听雨观鱼", "snow":"落雪观鱼"][pond.weather] ?? "池畔时光"
    }
    var body: some View {
        Group {
            if compact {
                ZStack(alignment: .bottomLeading) {
                    water
                    LinearGradient(colors: [.clear, .black.opacity(0.78)], startPoint: .center, endPoint: .bottom)
                    Link(destination: URL(string: "bichipond://pond")!) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Aqualume").font(.system(size: 18, weight: .semibold, design: .serif))
                        Text(pond.hasPond ? "\(pond.fish.count) 尾鱼儿 · 今日喂 \(pond.feedCount) 次" : "打开应用，迎接鱼儿")
                            .font(.system(size: 10)).minimumScaleFactor(0.8).lineLimit(1)
                    }.foregroundStyle(.white).padding(14)
                    }
                }
            } else {
                HStack(spacing: 0) {
                    water.overlay(alignment: .bottomLeading) {
                        Text(pond.hasPond ? "\(pond.fish.count) 尾鱼儿" : "一方小池塘")
                            .font(.system(size: 11, weight: .medium)).foregroundStyle(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(.black.opacity(0.38), in: Capsule()).padding(12)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Aqualume").font(.system(size: 19, weight: .medium, design: .serif))
                        Text(weather).font(.system(size: 10)).foregroundStyle(.secondary)
                        Text("今日投喂 \(pond.feedCount) 次").font(.system(size: 12)).monospacedDigit()
                            .padding(.top, 3)
                        Spacer(minLength: 0)
                        if #available(iOS 17.0, *), pond.hasPond {
                            Button(intent: FeedPondIntent()) {
                                Label("投喂", systemImage: "fish.fill").font(.system(size: 12, weight: .medium))
                                    .frame(maxWidth: .infinity).padding(.vertical, 7)
                            }
                            .buttonStyle(.plain).foregroundStyle(.white)
                            .background(Color(red: 0.27, green: 0.4, blue: 0.32), in: Capsule())
                            .accessibilityLabel("投喂鱼儿一次")
                        } else {
                            Text(pond.hasPond ? "轻点进入池塘" : "轻点创建池塘")
                                .font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                    }.foregroundStyle(Color(red: 0.2, green: 0.3, blue: 0.24))
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 0.96, green: 0.95, blue: 0.9))
                }
            }
        }
        .widgetURL(URL(string: "bichipond://pond"))
        .accessibilityElement(children: .contain)
    }
    private var water: some View {
        GeometryReader { geo in
            if #available(iOS 17.0, *), pond.hasPond {
                Button(intent: StirPondIntent()) {
                    waterScene(size: geo.size).overlay(alignment: .topTrailing) {
                        Label("逗鱼", systemImage: "water.waves")
                            .font(.system(size: 10, weight: .medium))
                            .padding(.horizontal, 9).padding(.vertical, 8)
                            .foregroundStyle(.white).background(.black.opacity(0.4), in: Capsule()).padding(8)
                    }
                }.buttonStyle(.plain).accessibilityLabel("逗鱼，让鱼儿游动")
            } else { waterScene(size: geo.size) }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
    }
    private func waterScene(size: CGSize) -> some View {
            ZStack {
                Image(pond.background == "lotus" ? "PondBackground" : "Backdrop-\(pond.background)").resizable()
                    .aspectRatio(["glassgarden", "reefroom", "foresttank", "neontank", "rocktank", "paludarium", "pagodatank", "redplanttank", "rivertank", "terracetank", "amazon", "aquascape", "dutch", "bonsai", "dragonstone", "pearl", "shipwreck", "crystal", "pottery", "seashell"].contains(pond.background) ? size.width / size.height : nil, contentMode: .fill)
                    .frame(width: size.width, height: size.height).clipped()
                if pond.night { Color(red: 0.01, green: 0.06, blue: 0.18).opacity(0.65) }
                ForEach(Array(pond.fish.prefix(compact ? 6 : 9).enumerated()), id: \.element.id) { index, fish in
                    let pose = PondWidgetMotion(index: index, seed: fish.seed, step: motionStep)
                    let scale = min(size.width, size.height) / 155 * min(1.5, max(0.45, fish.size))
                    Group {
                        if fish.species == "koi" {
                            WidgetKoiSprite(palette: fish.palette, colorHex: fish.color, tailAngle: pose.tailAngle, motionStep: motionStep, animates: !reduceMotion && !dimmed)
                        } else {
                            WidgetAquariumSprite(species: fish.species, colorHex: fish.color, tailAngle: pose.tailAngle, motionStep: motionStep, animates: !reduceMotion && !dimmed)
                        }
                    }
                        .frame(width: 48, height: 32)
                        .scaleEffect(scale)
                        .rotationEffect(.radians(pose.angle))
                        .position(x: pose.x * size.width, y: pose.y * size.height)
                        .animation(reduceMotion || dimmed ? nil : .easeInOut(duration: PondWidgetMotion.duration), value: motionStep)
                }
                Canvas { context, size in
                    if let date = pond.lastFeed, Date().timeIntervalSince(date) < 300 {
                        for i in 0..<7 {
                            let a = Double(i) * 2.4
                            let p = CGPoint(x: size.width * 0.5 + cos(a) * 11, y: size.height * 0.45 + sin(a) * 9)
                            context.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: 2.5, height: 2.5)), with: .color(.init(red: 0.9, green: 0.64, blue: 0.25)))
                        }
                    }
                }
            }
    }
}

/// Native path layers keep the head stable while the rear body and tail swing independently.
private struct WidgetKoiSprite: View {
    let palette: Int
    let colorHex: String?
    let tailAngle: Double
    let motionStep: Int
    let animates: Bool
    private var color: Color {
        if let custom = widgetFishColor(colorHex) { return custom }
        let colors: [Color] = [.init(red: 0.8, green: 0.2, blue: 0.12), .red,
            .init(red: 0.85, green: 0.63, blue: 0.2), .init(white: 0.14), .red,
            .init(white: 0.16), .init(red: 0.8, green: 0.16, blue: 0.1)]
        return colors[max(0, min(6, palette))]
    }
    private var base: Color { [2,5,6].contains(palette) ? color : .init(red: 0.96, green: 0.94, blue: 0.88) }
    private var beat: Animation? {
        animates ? .interpolatingSpring(stiffness: PondWidgetMotion.swimStiffness,
                                       damping: PondWidgetMotion.swimDamping) : nil
    }
    private func located(_ draw: (inout Path) -> Void) -> Path {
        var p = Path(); draw(&p)
        return p.applying(CGAffineTransform(translationX: 24, y: 16))
    }
    private var tail: Path {
        located { p in
            p.move(to: CGPoint(x: -11, y: 0))
            p.addQuadCurve(to: CGPoint(x: -22, y: -7), control: CGPoint(x: -16, y: -1))
            p.addQuadCurve(to: CGPoint(x: -21, y: 7), control: CGPoint(x: -17, y: 0)); p.closeSubpath()
        }
    }
    private var rear: Path {
        located { p in
            p.move(to: CGPoint(x: 2, y: -4.3))
            p.addQuadCurve(to: CGPoint(x: -13, y: -1.3), control: CGPoint(x: -7, y: -3.7))
            p.addQuadCurve(to: CGPoint(x: -13, y: 1.3), control: CGPoint(x: -15, y: 0))
            p.addQuadCurve(to: CGPoint(x: 2, y: 4.3), control: CGPoint(x: -7, y: 3.7)); p.closeSubpath()
        }
    }
    private var head: Path {
        located { p in
            p.move(to: CGPoint(x: -2, y: -4.3))
            p.addCurve(to: CGPoint(x: 13, y: -1.5), control1: CGPoint(x: 4, y: -5), control2: CGPoint(x: 10, y: -4))
            p.addQuadCurve(to: CGPoint(x: 13, y: 1.5), control: CGPoint(x: 16, y: 0))
            p.addCurve(to: CGPoint(x: -2, y: 4.3), control1: CGPoint(x: 10, y: 4), control2: CGPoint(x: 4, y: 5)); p.closeSubpath()
        }
    }
    private var fins: Path {
        located { p in
            for side in [-1.0, 1.0] {
                p.move(to: CGPoint(x: 4, y: side * 2.5))
                p.addQuadCurve(to: CGPoint(x: -1, y: side * 8), control: CGPoint(x: 1, y: side * 9))
                p.addLine(to: CGPoint(x: 0, y: side * 2)); p.closeSubpath()
            }
        }
    }
    var body: some View {
        ZStack {
            ZStack {
                tail.fill(base.opacity(0.83)).overlay(tail.stroke(.white.opacity(0.25), lineWidth: 0.5))
                    .rotationEffect(.degrees(tailAngle * 1.35), anchor: UnitPoint(x: 13.0 / 48, y: 0.5))
                    .animation(beat?.delay(0.06), value: motionStep)
                rear.fill(base)
                if ![2,4,5,6].contains(palette) {
                    Ellipse().fill(color).frame(width: 8, height: 5.6).position(x: 20, y: 16)
                }
                located { p in p.move(to: CGPoint(x: -11, y: 0)); p.addLine(to: .zero) }
                    .stroke(.white.opacity(0.25), lineWidth: 0.6)
            }
            .rotationEffect(.degrees(tailAngle * 0.4), anchor: UnitPoint(x: 0.5, y: 0.5))
            .animation(beat, value: motionStep)
            fins.fill(base.opacity(0.65))
            head.fill(base)
            if ![2,5,6].contains(palette) {
                Ellipse().fill(color).frame(width: palette == 4 ? 4 : 7, height: 6)
                    .position(x: palette == 4 ? 33 : 27.5, y: 16)
            }
            if palette == 1 {
                Ellipse().fill(.black).frame(width: 3, height: 3).position(x: 29.5, y: 14.5)
            }
            ForEach([-2.2, 2.2], id: \.self) { y in
                Ellipse().fill(.black).frame(width: 1.2, height: 1.2).position(x: 34.6, y: 16 + y)
            }
        }
        .frame(width: 48, height: 32)
        .rotationEffect(.degrees(-tailAngle * 0.08), anchor: UnitPoint(x: 35.0 / 48, y: 0.5))
        .animation(beat, value: motionStep)
        .accessibilityHidden(true)
    }
}


/// Small native silhouettes mirror the web collection without loading a WebView inside a widget.
private struct WidgetAquariumSprite: View {
    let species: String
    let colorHex: String?
    let tailAngle: Double
    let motionStep: Int
    let animates: Bool
    private var broadTail: Bool { ["guppy", "betta", "goldfish"].contains(species) }
    private var width: Double { ["goldfish", "discus", "tigerbarb", "corydoras", "ram", "oscar", "bristlenose", "blackskirt", "emperor"].contains(species) ? 6 : ["neon", "zebra", "guppy", "harlequin", "cardinal", "rummynose", "whitecloud", "ember", "glasscat", "denison", "arowana", "firefish"].contains(species) ? 2.6 : 4.1 }
    private var color: Color {
        if let custom = widgetFishColor(colorHex) { return custom }
        switch species {
        case "betta": return .init(red: 0.18, green: 0.34, blue: 0.8)
        case "neon": return .init(red: 0.08, green: 0.34, blue: 0.4)
        case "zebra", "angel", "guppy": return .init(red: 0.7, green: 0.8, blue: 0.75)
        case "molly": return .init(red: 0.12, green: 0.2, blue: 0.21)
        case "swordtail": return .init(red: 0.86, green: 0.28, blue: 0.16)
        case "tigerbarb", "ram": return .init(red: 0.9, green: 0.69, blue: 0.33)
        case "harlequin": return .init(red: 0.84, green: 0.6, blue: 0.52)
        case "corydoras": return .init(red: 0.86, green: 0.83, blue: 0.73)
        case "pearlgourami": return .init(red: 0.72, green: 0.7, blue: 0.62)
        case "rainbow": return .init(red: 0.25, green: 0.55, blue: 0.67)
        case "bluetang": return .init(red: 0.16, green: 0.4, blue: 0.83)
        case "yellowtang": return .init(red: 0.94, green: 0.84, blue: 0.17)
        case "royalgramma": return .init(red: 0.53, green: 0.3, blue: 0.76)
        case "cardinal": return .init(red: 0.3451, green: 0.4235, blue: 0.4667)
        case "rummynose": return .init(red: 0.7216, green: 0.7843, blue: 0.7451)
        case "blackskirt": return .init(red: 0.6706, green: 0.7216, blue: 0.7098)
        case "ember": return .init(red: 0.9137, green: 0.5255, blue: 0.2)
        case "whitecloud": return .init(red: 0.4471, green: 0.5294, blue: 0.4941)
        case "cherrybarb": return .init(red: 0.7412, green: 0.2275, blue: 0.2118)
        case "denison": return .init(red: 0.7412, green: 0.7725, blue: 0.6824)
        case "dwarfgourami": return .init(red: 0.8196, green: 0.349, blue: 0.2314)
        case "honeygourami": return .init(red: 0.8745, green: 0.6941, blue: 0.2863)
        case "oscar": return .init(red: 0.1882, green: 0.2314, blue: 0.2157)
        case "arowana": return .init(red: 0.6824, green: 0.749, blue: 0.7176)
        case "bristlenose": return .init(red: 0.3412, green: 0.3255, blue: 0.2627)
        case "clownloach": return .init(red: 0.9137, green: 0.6392, blue: 0.2588)
        case "glasscat": return .init(red: 0.7294, green: 0.8039, blue: 0.7765)
        case "emperor": return .init(red: 0.1529, green: 0.3294, blue: 0.6431)
        case "copperband": return .init(red: 0.8706, green: 0.8745, blue: 0.8157)
        case "banggai": return .init(red: 0.7922, green: 0.8118, blue: 0.7529)
        case "mandarin": return .init(red: 0.1294, green: 0.5294, blue: 0.6078)
        case "chromis": return .init(red: 0.4196, green: 0.7216, blue: 0.6902)
        case "firefish": return .init(red: 0.9333, green: 0.898, blue: 0.8078)
        default: return .init(red: 0.93, green: 0.48, blue: 0.12)
        }
    }
    private var fishBody: Path {
        Path { p in
            p.move(to: CGPoint(x: 39, y: 16))
            p.addCurve(to: CGPoint(x: 17, y: 14.7), control1: CGPoint(x: 34, y: 16 - width * 1.7), control2: CGPoint(x: 25, y: 16 - width))
            p.addLine(to: CGPoint(x: 17, y: 17.3))
            p.addCurve(to: CGPoint(x: 39, y: 16), control1: CGPoint(x: 25, y: 16 + width), control2: CGPoint(x: 34, y: 16 + width * 1.7))
        }
    }
    var body: some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 19, y: 16))
                p.addQuadCurve(to: CGPoint(x: 4, y: broadTail ? 7 : 11), control: CGPoint(x: 11, y: 12))
                p.addQuadCurve(to: CGPoint(x: 4, y: broadTail ? 25 : 21), control: CGPoint(x: broadTail ? 1 : 10, y: 16))
                p.closeSubpath()
                if species == "swordtail" {
                    p.move(to: CGPoint(x: 12, y: 18)); p.addLine(to: CGPoint(x: 1, y: 25))
                    p.addLine(to: CGPoint(x: 10, y: 20)); p.closeSubpath()
                }
            }.fill(["bluetang", "royalgramma", "rainbow"].contains(species) && colorHex == nil ? Color.yellow.opacity(0.85) : species == "guppy" ? Color.orange.opacity(0.85) : color.opacity(0.8))
                .rotationEffect(.degrees(tailAngle), anchor: UnitPoint(x: 19.0 / 48, y: 0.5))
                .animation(animates ? .interpolatingSpring(stiffness: PondWidgetMotion.swimStiffness, damping: PondWidgetMotion.swimDamping) : nil, value: motionStep)
            Canvas { context, _ in
                context.fill(fishBody, with: .color(color))
                var detail = context; detail.clip(to: fishBody)
                if ["clownfish", "angel", "copperband", "banggai", "blackskirt", "clownloach"].contains(species) {
                    for x in [21.0, 29.0, 36.0] {
                        detail.fill(Path(CGRect(x: x - 2.5, y: 5, width: 5, height: 22)), with: .color(.black.opacity(0.8)))
                        if species == "clownfish" { detail.fill(Path(CGRect(x: x - 1.6, y: 5, width: 3.2, height: 22)), with: .color(.white)) }
                    }
                }
                if ["neon", "zebra", "discus", "cardinal", "whitecloud", "denison", "emperor", "dwarfgourami"].contains(species) {
                    for y in [-1.6, 0, 1.6] {
                        var stripe = Path(); stripe.move(to: CGPoint(x: 18, y: 16 + y)); stripe.addLine(to: CGPoint(x: 38, y: 16 + y))
                        detail.stroke(stripe, with: .color(species == "zebra" ? .blue.opacity(0.7) : .cyan), lineWidth: 0.8)
                    }
                    if ["neon", "cardinal"].contains(species) { detail.fill(Path(CGRect(x: 17, y: 17, width: 10, height: 4)), with: .color(.red)) }
                }
                if ["tigerbarb", "corydoras"].contains(species) {
                    for x in (species == "tigerbarb" ? [20.0, 25, 30, 36] : [20.0, 36]) {
                        detail.fill(Path(CGRect(x: x - 1.1, y: 6, width: 2.2, height: 20)), with: .color(.black.opacity(0.85)))
                    }
                }
                if species == "rummynose" { detail.fill(Path(ellipseIn: CGRect(x: 32, y: 10, width: 8, height: 12)), with: .color(.red)) }
                if species == "harlequin" {
                    var wedge = Path(); wedge.move(to: CGPoint(x: 18, y: 16)); wedge.addLine(to: CGPoint(x: 29, y: 12)); wedge.addLine(to: CGPoint(x: 29, y: 20)); wedge.closeSubpath()
                    detail.fill(wedge, with: .color(.init(white: 0.12)))
                }
                if ["rainbow", "royalgramma", "firefish"].contains(species) {
                    detail.fill(Path(CGRect(x: 16, y: 5, width: 12, height: 22)), with: .color((colorHex == nil ? Color.yellow : color).opacity(0.85)))
                }
                if species == "bluetang" {
                    detail.stroke(Path(ellipseIn: CGRect(x: 22, y: 12.5, width: 12, height: 7)), with: .color(.init(white: 0.12)), lineWidth: 1.6)
                }
                if ["pearlgourami", "bristlenose", "banggai"].contains(species) {
                    detail.fill(Path(CGRect(x: 18, y: 15.5, width: 22, height: 1)), with: .color(.black.opacity(0.8)))
                    for i in 0..<15 {
                        detail.fill(Path(ellipseIn: CGRect(x: 20 + Double(i % 5) * 3.4, y: 12 + Double(i / 5) * 3.5, width: 0.9, height: 0.9)), with: .color(.white.opacity(0.85)))
                    }
                }
                if species == "mandarin" {
                    for i in 0..<6 { var curve=Path();curve.move(to:CGPoint(x:19+Double(i)*3,y:11));curve.addQuadCurve(to:CGPoint(x:21+Double(i)*3,y:21),control:CGPoint(x:27+Double(i)*2,y:16));detail.stroke(curve,with:.color(.orange),lineWidth:1.3) }
                }
                if species == "oscar" { detail.stroke(Path(ellipseIn:CGRect(x:23,y:12,width:7,height:8)),with:.color(.orange),lineWidth:1.6) }
                if species == "glasscat" { detail.fill(Path(CGRect(x:17,y:15.7,width:22,height:0.6)),with:.color(.white)) }
                if species == "ram" {
                    detail.fill(Path(ellipseIn: CGRect(x: 27, y: 12.5, width: 4, height: 7)), with: .color(.black.opacity(0.85)))
                    for i in 0..<6 {
                        detail.fill(Path(ellipseIn: CGRect(x: 20 + Double(i % 3) * 3, y: 13 + Double(i / 3) * 5, width: 1.4, height: 1.4)), with: .color(.cyan))
                    }
                }
                for side in [-1.0, 1.0] {
                    var fin = Path(); fin.move(to: CGPoint(x: 31, y: 16 + side * 2))
                    fin.addLine(to: CGPoint(x: species == "angel" ? 15 : 25, y: 16 + side * (species == "betta" ? 10 : 7)))
                    fin.addLine(to: CGPoint(x: 26, y: 16 + side * 2)); fin.closeSubpath()
                    context.fill(fin, with: .color(color.opacity(0.55)))
                    context.fill(Path(ellipseIn: CGRect(x: 35, y: 15.5 + side * 1.5, width: 1, height: 1)), with: .color(.black))
                }
            }
        }.frame(width: 48, height: 32).accessibilityHidden(true)
    }
}

private func widgetFishColor(_ hex: String?) -> Color? {
    guard let hex, hex.count == 7, hex.first == "#", let value = UInt32(hex.dropFirst(), radix: 16) else { return nil }
    return Color(red: Double((value >> 16) & 255) / 255, green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255)
}

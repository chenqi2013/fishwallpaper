import SwiftUI
import WatchKit
import Combine

@main
struct PondWatchApp: App {
    var body: some Scene { WindowGroup { WatchPondView() } }
}

private struct Koi {
    var x: Double
    var y: Double
    var angle: Double
    var phase: Double
    let color: Color
}
private struct Food: Identifiable {
    let id = UUID()
    var point: CGPoint
    var age = 0.0
}

private final class WatchPond: ObservableObject {
    @Published var fish: [Koi] = WatchPond.initialFish()
    private static func initialFish() -> [Koi] {
        let colors: [Color] = [.orange, .red, .yellow, .white]
        return (0..<8).map { i in
            let x = Double(i % 4 + 1) / 5.0
            let y = Double(i / 4 + 1) / 3.0
            return Koi(x: x, y: y, angle: Double(i) * 1.7, phase: Double(i), color: colors[i % 4])
        }
    }
    @Published var food: [Food] = []
    @Published var ripple: CGPoint?
    @Published var rippleAge = 2.0
    private(set) var eaten = 0
    private var last: Date?
    func resetClock() { last = nil }
    func feed(at point: CGPoint) {
        guard food.count <= 36 else { return }
        for _ in 0..<6 {
            food.append(Food(point: CGPoint(x: min(0.95, max(0.05, point.x + .random(in: -0.055...0.055))),
                                           y: min(0.95, max(0.05, point.y + .random(in: -0.055...0.055))))))
        }
        ripple = point; rippleAge = 0
    }
    func step(_ date: Date, speed: Double, reduceMotion: Bool) {
        guard let previous = last else { last = date; return }
        last = date
        let dt = min(0.1, max(0, date.timeIntervalSince(previous)))
        rippleAge += dt
        for i in food.indices { food[i].age += dt }
        food.removeAll { $0.age > 16 }
        for i in fish.indices {
            var f = fish[i]
            var target = f.angle + sin(date.timeIntervalSinceReferenceDate * 0.6 + Double(i)) * 0.025
            if let nearest = food.min(by: { hypot($0.point.x - f.x, $0.point.y - f.y) < hypot($1.point.x - f.x, $1.point.y - f.y) }) {
                target = atan2(nearest.point.y - f.y, nearest.point.x - f.x)
                if hypot(nearest.point.x - f.x, nearest.point.y - f.y) < 0.045 { food.removeAll { $0.id == nearest.id }; eaten += 1 }
            } else if f.x < 0.12 || f.x > 0.88 || f.y < 0.12 || f.y > 0.88 {
                target = atan2(0.5 - f.y, 0.5 - f.x)
            }
            let delta = atan2(sin(target - f.angle), cos(target - f.angle))
            f.angle += max(-dt * 2, min(dt * 2, delta))
            let v = (food.isEmpty ? 0.045 : 0.1) * speed * (reduceMotion ? 0.4 : 1)
            f.x = min(0.96, max(0.04, f.x + cos(f.angle) * dt * v))
            f.y = min(0.96, max(0.04, f.y + sin(f.angle) * dt * v))
            f.phase += dt * (food.isEmpty ? 4 : 8)
            fish[i] = f
        }
    }
}

struct WatchPondView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var pond = WatchPond()
    @AppStorage("feedCount") private var feedCount = 0
    @AppStorage("night") private var night = false
    @AppStorage("speed") private var speed = 1.0
    @State private var settings = false
    private let timer = Timer.publish(every: 1.0 / 20, on: .main, in: .common).autoconnect()
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(red: 0.05, green: 0.22, blue: 0.18).opacity(night ? 0.7 : 0.16).ignoresSafeArea()
                Canvas { context, size in
                    for (i, f) in pond.fish.enumerated() {
                        drawFish(context, at: CGPoint(x: f.x * size.width, y: f.y * size.height),
                                 angle: f.angle, phase: f.phase, color: f.color, scale: i % 3 == 0 ? 1.15 : 0.9)
                    }
                    for pellet in pond.food {
                        let r = CGRect(x: pellet.point.x * size.width - 1.5, y: pellet.point.y * size.height - 1.5, width: 3, height: 3)
                        context.fill(Path(ellipseIn: r), with: .color(.init(red: 0.85, green: 0.65, blue: 0.3)))
                    }
                    if let p = pond.ripple, pond.rippleAge < 1.8 {
                        let radius = pond.rippleAge * 28 + 4
                        let rect = CGRect(x: p.x * size.width - radius, y: p.y * size.height - radius, width: radius * 2, height: radius * 2)
                        context.stroke(Path(ellipseIn: rect), with: .color(.white.opacity((1 - pond.rippleAge / 1.8) * 0.7)), lineWidth: 1)
                    }
                }
                .contentShape(Rectangle())
                .gesture(SpatialTapGesture().onEnded { tap in
                    feed(at: CGPoint(x: tap.location.x / geo.size.width, y: tap.location.y / geo.size.height))
                })
                .accessibilityLabel("锦鲤池塘")
                .accessibilityHint("轻点投喂锦鲤")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { feed(at: CGPoint(x: 0.5, y: 0.5)) }
                VStack {
                    Spacer()
                    Text("Aqualume").font(.system(size: 17, weight: .medium, design: .serif))
                    Text("已投喂 \(feedCount) 次").font(.system(size: 10)).opacity(0.8)
                    HStack {
                        Button { feed(at: CGPoint(x: 0.5, y: 0.58)) } label: { Label("投喂", systemImage: "fish") }
                        Button { settings = true } label: { Image(systemName: "slider.horizontal.3") }
                            .accessibilityLabel("池塘设置")
                    }.font(.system(size: 12)).buttonStyle(.bordered).fixedSize()
                }.padding(.bottom, 10).foregroundStyle(.white).shadow(radius: 3)
                .opacity(dimmed ? 0 : 1)
            }
            .background {
                GeometryReader { background in
                    Image("PondBackground").resizable().scaledToFill()
                        .frame(width: background.size.width, height: background.size.height).clipped()
                }.ignoresSafeArea()
            }
            .onReceive(timer) { date in
                guard scenePhase == .active, !dimmed else { pond.resetClock(); return }
                pond.step(date, speed: speed, reduceMotion: reduceMotion)
            }
        }
        .onAppear {
            #if DEBUG
            if ProcessInfo.processInfo.environment["BICHI_SELFTEST"] == "1" { smokeTest() }
            #endif
        }
        .sheet(isPresented: $settings) {
            NavigationStack {
                Form {
                    Toggle("月下观鱼", isOn: $night)
                    VStack(alignment: .leading) {
                        Text("游动速度")
                        Slider(value: $speed, in: 0.3...2, step: 0.1)
                    }
                    Text("8 尾锦鲤 · 轻点水面投喂\n投喂记录保存在这只手表上。")
                        .font(.footnote).foregroundStyle(.secondary)
                }.navigationTitle("池塘设置")
            }
        }
    }
    #if DEBUG
    private func smokeTest() {
        let before = feedCount
        feed(at: CGPoint(x: 0.5, y: 0.5))
        let initial = Date()
        pond.resetClock()
        for i in 0...220 { pond.step(initial.addingTimeInterval(Double(i) * 0.05), speed: 1, reduceMotion: false) }
        let bounded = pond.fish.allSatisfy { $0.x.isFinite && $0.y.isFinite && (0...1).contains($0.x) && (0...1).contains($0.y) }
        let report: [String: Any] = ["fish": pond.fish.count, "feed": feedCount == before + 1,
            "savedCount": UserDefaults.standard.integer(forKey: "feedCount"), "eaten": pond.eaten, "bounded": bounded]
        if let data = try? JSONSerialization.data(withJSONObject: report, options: .sortedKeys) {
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("apple-smoke.json")
            try? data.write(to: url)
        }
        pond.resetClock()
    }
    #endif
    private func feed(at point: CGPoint) {
        guard pond.food.count <= 36 else { return }
        pond.feed(at: point); feedCount += 1
        WKInterfaceDevice.current().play(.click)
    }
    private func drawFish(_ context: GraphicsContext, at point: CGPoint, angle: Double, phase: Double, color: Color, scale: Double) {
        var c = context
        c.translateBy(x: point.x, y: point.y)
        c.rotate(by: .radians(angle)); c.scaleBy(x: scale, y: scale)
        let sway = sin(phase) * 3
        var tail = Path()
        tail.move(to: CGPoint(x: -9, y: 0))
        tail.addQuadCurve(to: CGPoint(x: -20, y: sway - 7), control: CGPoint(x: -15, y: sway))
        tail.addQuadCurve(to: CGPoint(x: -20, y: sway + 7), control: CGPoint(x: -17, y: sway))
        tail.closeSubpath()
        c.fill(tail, with: .color(color.opacity(0.75)))
        c.fill(Path(ellipseIn: CGRect(x: -3, y: -8, width: 8, height: 16)), with: .color(.white.opacity(0.42)))
        c.fill(Path(ellipseIn: CGRect(x: -12, y: -4.5, width: 25, height: 9)), with: .color(.white.opacity(0.95)))
        c.fill(Path(ellipseIn: CGRect(x: -7, y: -4, width: 12, height: 8)), with: .color(color))
        c.fill(Path(ellipseIn: CGRect(x: 6, y: -3, width: 5, height: 6)), with: .color(color))
        for y in [-2.5, 2.5] { c.fill(Path(ellipseIn: CGRect(x: 9, y: y - 0.7, width: 1.5, height: 1.5)), with: .color(.black)) }
    }
}

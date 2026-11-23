import Foundation

/// Endpoint poses for WidgetKit's short, system-rendered transitions. No timer or live simulation.
struct PondWidgetMotion: Equatable {
    static let duration = 1.8
    static let swimStiffness = 225.0
    static let swimDamping = 3.5
    let x: Double
    let y: Double
    let angle: Double
    let tailAngle: Double

    init(index: Int, seed: Double, step: Int) {
        let phase = Double(index) * 2.399 + seed.truncatingRemainder(dividingBy: 17) * 0.1 + Double(step) * 0.36
        x = 0.5 + cos(phase) * (index.isMultiple(of: 2) ? 0.29 : 0.18)
        y = 0.4 + sin(phase) * 0.25
        // Keep the angle unwrapped so each update turns only a little, including across full circles.
        angle = phase + .pi / 2
        tailAngle = (step + index).isMultiple(of: 2) ? -22 : 22
    }
}

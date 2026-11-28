import Foundation

/// The system advances each timer once a second. Sixteen staggered font lanes
/// and exclusive shutters interleave those ticks into an eight-FPS, 30-second loop.
enum PondWidgetMotion {
    static let framesPerSecond = 8
    static let duration = 30.0
    static let fontCount = framesPerSecond * 2
    static let framesPerFont = 15
    static let frameCount = fontCount * framesPerFont

    static func frame(font: Int, seconds: Int) -> Int {
        font + fontCount * ((seconds % 60) / 2 % framesPerFont)
    }
}

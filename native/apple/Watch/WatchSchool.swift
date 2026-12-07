import Foundation

struct WatchSpecies: Codable, Identifiable {
    let id: String
    let name: String
    let texture: String
    let finColor: String
    let widths: [Double]
    let size: Double
    let base: String
    let cruise: Double
    var watchSize: Double { size / 0.9 * 0.52 }
}
struct WatchFishPlan: Identifiable, Equatable {
    let id: String
    var count: Int
    var size: Double
    var color: String?
    var resize = false
    var recolor = false
}
struct WatchFishRecord: Codable, Equatable {
    let style: Int
    let species: String
    let size: Double
    let color: String?
}
enum WatchSchoolError: LocalizedError {
    case invalid, capacity
    var errorDescription: String? {
        switch self {
        case .invalid: return PondL.text("请检查鱼群设置：大小为 50%–500%，数量不能为负数。")
        case .capacity: return PondL.text("手表最多放入 24 条鱼，请减少数量。")
        }
    }
}
enum WatchFishColor {
    static func valid(_ hex: String?) -> Bool {
        guard let hex else { return true }
        return hex.range(of: "^#[0-9a-fA-F]{6}$", options: .regularExpression) != nil
    }
    static func rgb(_ hex: String) -> (Double, Double, Double) {
        let v = UInt64(hex.dropFirst(), radix: 16) ?? 0x64c6d1
        return (Double((v >> 16) & 255) / 255, Double((v >> 8) & 255) / 255, Double(v & 255) / 255)
    }
    static func hsv(_ hex: String) -> [Double] {
        let (r,g,b) = rgb(hex), hi = max(r,g,b), lo = min(r,g,b), d = hi-lo
        var h = 0.0
        if d > 0 {
            if hi == r { h = (g-b)/d }
            else if hi == g { h = (b-r)/d + 2 }
            else { h = (r-g)/d + 4 }
            h = (h/6 + 1).truncatingRemainder(dividingBy: 1)
        }
        return [h, hi == 0 ? 0 : d/hi, hi]
    }
    static func hex(_ hsv: [Double]) -> String {
        let h = min(1,max(0,hsv[0])) * 6, s = min(1,max(0,hsv[1])), v = min(1,max(0,hsv[2]))
        let c = v*s, x = c*(1-abs(h.truncatingRemainder(dividingBy: 2)-1)), m = v-c
        let colors = [(c,x,0.0),(x,c,0.0),(0.0,c,x),(0.0,x,c),(x,0.0,c),(c,0.0,x)]
        let (r,g,b) = colors[min(5,Int(h))]
        return String(format:"#%02x%02x%02x",Int(((r+m)*255).rounded()),Int(((g+m)*255).rounded()),Int(((b+m)*255).rounded()))
    }
}
struct WatchSchoolStore {
    #if LIVINGFISH_SCREENSAVER
    static let limit = 90
    #else
    static let limit = 24
    #endif
    let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    func load(catalog: [WatchSpecies]) -> [WatchFishRecord]? {
        guard let data = defaults.data(forKey: "watchFishSchool.v1"),
              let rows = try? JSONDecoder().decode([WatchFishRecord].self, from: data),
              Self.valid(rows, catalog: catalog) else { return nil }
        return rows
    }
    static func valid(_ rows: [WatchFishRecord], catalog: [WatchSpecies]) -> Bool {
        rows.count <= limit && Set(rows.map(\.style)).count == rows.count && rows.allSatisfy { r in
            guard let info = catalog.first(where: { $0.id == r.species }) else { return false }
            return r.style >= 0 && r.style < 1_000_000 && r.size.isFinite &&
                r.size >= info.watchSize * 0.5 - 0.00001 && r.size <= info.watchSize * 5 + 0.00001 && WatchFishColor.valid(r.color)
        }
    }
    func save(_ fish: [Koi], catalog: [WatchSpecies]) throws {
        let rows = fish.map { WatchFishRecord(style: $0.style, species: $0.species, size: $0.size, color: $0.color) }
        guard Self.valid(rows, catalog: catalog) else { throw WatchSchoolError.invalid }
        defaults.set(try JSONEncoder().encode(rows), forKey: "watchFishSchool.v1")
    }
}

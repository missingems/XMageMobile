import UIKit

nonisolated enum TableColors {
    static let ink = UIColor(red: 0.086, green: 0.125, blue: 0.165, alpha: 1)
    static let night = UIColor(red: 0.118, green: 0.204, blue: 0.251, alpha: 1)
    static let slate = UIColor(red: 0.208, green: 0.322, blue: 0.353, alpha: 1)
    static let walnut = UIColor(red: 0.420, green: 0.259, blue: 0.149, alpha: 1)
    static let brass = UIColor(red: 0.788, green: 0.604, blue: 0.271, alpha: 1)
    static let brassLight = UIColor(red: 1.0, green: 0.890, blue: 0.631, alpha: 1)
    static let brassDark = UIColor(red: 0.478, green: 0.325, blue: 0.125, alpha: 1)
    static let parchment = UIColor(red: 0.957, green: 0.902, blue: 0.776, alpha: 1)
    static let ember = UIColor(red: 1.0, green: 0.478, blue: 0.184, alpha: 1)
    static let mint = UIColor(red: 0.361, green: 1.0, blue: 0.788, alpha: 1)
    static let rose = UIColor(red: 1.0, green: 0.302, blue: 0.369, alpha: 1)
    static let azure = UIColor(red: 0.361, green: 0.722, blue: 1.0, alpha: 1)

    static func key(_ colors: [String], isLand: Bool, isArtifact: Bool) -> String {
        if colors.count > 1 { return "gold" }
        if let color = colors.first?.lowercased(), ["w", "u", "b", "r", "g"].contains(color) { return color }
        if isLand { return "land" }
        return "artifact"
    }

    static func color(_ key: String) -> UIColor {
        switch key {
        case "w": UIColor(red: 0.91, green: 0.87, blue: 0.75, alpha: 1)
        case "u": UIColor(red: 0.18, green: 0.50, blue: 0.76, alpha: 1)
        case "b": UIColor(red: 0.30, green: 0.25, blue: 0.34, alpha: 1)
        case "r": UIColor(red: 0.77, green: 0.28, blue: 0.18, alpha: 1)
        case "g": UIColor(red: 0.31, green: 0.54, blue: 0.27, alpha: 1)
        case "gold": UIColor(red: 0.84, green: 0.67, blue: 0.29, alpha: 1)
        case "land": UIColor(red: 0.54, green: 0.45, blue: 0.36, alpha: 1)
        default: UIColor(red: 0.55, green: 0.60, blue: 0.63, alpha: 1)
        }
    }
}

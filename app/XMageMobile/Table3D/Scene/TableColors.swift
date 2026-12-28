import UIKit

nonisolated enum TableColors {
    static let ink = UIColor(red: 0.047, green: 0.075, blue: 0.122, alpha: 1)
    static let night = UIColor(red: 0.078, green: 0.129, blue: 0.208, alpha: 1)
    static let slate = UIColor(red: 0.153, green: 0.231, blue: 0.349, alpha: 1)
    static let panel = UIColor(red: 0.106, green: 0.169, blue: 0.267, alpha: 1)
    static let line = UIColor(red: 0.345, green: 0.451, blue: 0.604, alpha: 1)
    static let gold = UIColor(red: 1.0, green: 0.851, blue: 0.541, alpha: 1)
    static let lineDark = UIColor(red: 0.227, green: 0.318, blue: 0.455, alpha: 1)
    static let paper = UIColor(red: 0.925, green: 0.945, blue: 0.973, alpha: 1)
    static let accent = UIColor(red: 0.941, green: 0.651, blue: 0.235, alpha: 1)
    static let paperDark = UIColor(red: 0.80, green: 0.80, blue: 0.76, alpha: 1)
    static let ivory = UIColor(red: 0.96, green: 0.945, blue: 0.90, alpha: 1)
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

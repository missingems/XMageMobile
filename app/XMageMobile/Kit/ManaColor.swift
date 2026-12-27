import SwiftUI

nonisolated enum ManaColor: String, CaseIterable, Sendable {
    case white = "W", blue = "U", black = "B", red = "R", green = "G"

    var title: String {
        switch self {
        case .white: "White"
        case .blue: "Blue"
        case .black: "Black"
        case .red: "Red"
        case .green: "Green"
        }
    }

    var symbol: String {
        switch self {
        case .white: "sun.max.fill"
        case .blue: "drop.fill"
        case .black: "moon.fill"
        case .red: "flame.fill"
        case .green: "leaf.fill"
        }
    }

    var light: Color {
        switch self {
        case .white: Color(red: 1.0, green: 0.96, blue: 0.78)
        case .blue: Color(red: 0.45, green: 0.76, blue: 1.0)
        case .black: Color(red: 0.64, green: 0.53, blue: 0.74)
        case .red: Color(red: 1.0, green: 0.52, blue: 0.35)
        case .green: Color(red: 0.52, green: 0.83, blue: 0.42)
        }
    }

    var dark: Color {
        switch self {
        case .white: Color(red: 0.80, green: 0.63, blue: 0.27)
        case .blue: Color(red: 0.09, green: 0.33, blue: 0.67)
        case .black: Color(red: 0.19, green: 0.13, blue: 0.26)
        case .red: Color(red: 0.67, green: 0.14, blue: 0.10)
        case .green: Color(red: 0.11, green: 0.40, blue: 0.18)
        }
    }
}

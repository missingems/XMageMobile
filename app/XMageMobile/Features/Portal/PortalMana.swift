import SwiftUI

nonisolated enum PortalMana: String, CaseIterable, Sendable {
    case white = "W", blue = "U", black = "B", red = "R", green = "G", colorless = "C", any = "*"

    private static let basics: [String: PortalMana] = ["Plains": .white, "Island": .blue, "Swamp": .black, "Mountain": .red, "Forest": .green]

    static func kinds(of card: Card) -> [PortalMana] {
        if card.faceDown { return [.colorless] }
        let basic = basics[card.name]
        let adding = card.rules.flatMap { rule in
            rule.split(whereSeparator: { $0 == "." || $0 == "\n" }).compactMap { sentence in
                sentence.firstRange(of: /\badd\b/.ignoresCase()).map { String(sentence[$0.upperBound...]) }
            }
        }
        guard !card.rules.isEmpty else {
            if let basic { return [basic] }
            let identity = (card.colorIdentity ?? []).compactMap { PortalMana(rawValue: $0.uppercased()) }
            return identity.isEmpty ? [.colorless] : identity
        }
        let words = adding.joined(separator: " ")
        if words.contains(/any (one )?(color|type)|chosen color|mana of/.ignoresCase()) { return [.any] }
        let coloured = [white, blue, black, red, green].filter { $0 == basic || words.contains("{\($0.rawValue)}") }
        if !coloured.isEmpty { return coloured }
        return words.contains("{C}") ? [.colorless] : []
    }

    static func pays(_ kinds: [PortalMana], cost: String?) -> Bool {
        guard !kinds.isEmpty else { return false }
        guard let cost else { return true }
        let symbols = cost.matches(of: /\{([^}]+)\}/).map { String($0.output.1).uppercased() }
        guard !symbols.isEmpty else { return true }
        return symbols.contains { symbol in
            let parts = symbol.split(separator: "/").compactMap { $0 == "P" ? nil : PortalMana(rawValue: String($0)) }
            if parts.isEmpty || symbol.contains(where: \.isNumber) { return true }
            return parts.contains(where: kinds.contains) || (kinds.contains(.any) && parts != [.colorless])
        }
    }

    var tint: Color {
        switch self {
        case .white: Color(red: 0.98, green: 0.95, blue: 0.80)
        case .blue: Color(red: 0.36, green: 0.68, blue: 0.95)
        case .black: Color(red: 0.62, green: 0.56, blue: 0.66)
        case .red: Color(red: 0.97, green: 0.45, blue: 0.33)
        case .green: Color(red: 0.40, green: 0.75, blue: 0.45)
        case .colorless: Color(red: 0.84, green: 0.82, blue: 0.86)
        case .any: Color(red: 0.96, green: 0.84, blue: 0.52)
        }
    }

    var symbol: String {
        switch self {
        case .white: "sun.max.fill"
        case .blue: "drop.fill"
        case .black: "moon.fill"
        case .red: "flame.fill"
        case .green: "leaf.fill"
        case .colorless: "diamond.fill"
        case .any: "star.fill"
        }
    }
}

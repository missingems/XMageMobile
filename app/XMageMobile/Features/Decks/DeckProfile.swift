import Foundation

nonisolated struct DeckProfile: Hashable, Sendable {
    var count: Int
    var colors: [String]
    var cover: DeckLine?
    var facts: [String: CardFacts]

    var curve: [Int] = Array(repeating: 0, count: 8)
    var pips: [String: Int] = [:]

    init(list: DeckList, facts: [String: CardFacts]) {
        self.facts = facts
        count = list.count
        let playing = list.lines.filter { $0.section != .side }
        let leaders = list.commanders
        let identity = (leaders.isEmpty ? playing.filter { facts[$0.frontName]?.isLand == false } : leaders)
            .flatMap { facts[$0.frontName]?.colorIdentity ?? [] }
        colors = ["W", "U", "B", "R", "G"].filter(identity.contains)
        cover = leaders.first ?? playing.filter { facts[$0.frontName]?.isLand == false }
            .max { Self.weight($0, facts) < Self.weight($1, facts) } ?? playing.first
        for line in playing {
            guard let fact = facts[line.frontName], !fact.isLand else { continue }
            curve[min(7, max(0, Int(fact.manaValue)))] += line.count
            for color in ["W", "U", "B", "R", "G"] {
                let uses = fact.manaCost.filter { String($0) == color }.count
                if uses > 0 { pips[color, default: 0] += uses * line.count }
            }
        }
    }

    private static func weight(_ line: DeckLine, _ facts: [String: CardFacts]) -> Double {
        guard let fact = facts[line.frontName] else { return 0 }
        let rarity: Double = switch fact.rarity {
        case "mythic": 40
        case "rare": 20
        default: 0
        }
        return rarity + (fact.typeLine.contains("Creature") || fact.typeLine.contains("Planeswalker") ? 10 : 0)
            + Double(line.count) * 2 + min(fact.manaValue, 6)
    }
}

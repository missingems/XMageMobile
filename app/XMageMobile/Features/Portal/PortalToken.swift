import Foundation

nonisolated struct PortalToken: Identifiable, Equatable, Sendable {
    enum Tone: Equatable, Sendable {
        case ability, growth, harm, other
    }

    let id: String
    var symbol: String?
    var text: String?
    var tone = Tone.ability

    static let limit = 4

    static func tokens(for card: Card) -> [PortalToken] {
        guard !card.faceDown else { return [] }
        var counters: [PortalToken] = []
        var abilities = card.showsPowerToughness ? Keyword.parse(card.rules) : []
        for counter in card.counters where counter.count > 0 {
            let name = counter.name.lowercased()
            if name == "loyalty", card.loyalty != nil { continue }
            if name == "defense", card.defense != nil { continue }
            if let keyword = Keyword.allCases.first(where: { $0.title.lowercased() == name }) {
                if !abilities.contains(keyword) { abilities.append(keyword) }
                continue
            }
            counters.append(token(name, count: counter.count))
        }
        let all = abilities.map { PortalToken(id: $0.rawValue, symbol: $0.systemImage) } + counters
        guard all.count > limit else { return all }
        let kept = Array(counters.suffix(limit - 1))
        let room = limit - 1 - kept.count
        return [PortalToken(id: "more", symbol: "ellipsis")] + all.prefix(abilities.count).prefix(room) + kept
    }

    static func isFlying(_ card: Card) -> Bool {
        guard !card.faceDown, card.showsPowerToughness else { return false }
        return Keyword.parse(card.rules).contains(.flying) || card.counters.contains { $0.count > 0 && $0.name.lowercased() == "flying" }
    }

    private static func token(_ name: String, count: Int) -> PortalToken {
        switch name {
        case "p1p1", "+1/+1": return PortalToken(id: name, text: "+\(count)", tone: .growth)
        case "m1m1", "-1/-1": return PortalToken(id: name, text: "−\(count)", tone: .harm)
        default: break
        }
        let amount = count > 1 ? "\(count)" : nil
        let symbol: String? = switch name {
        case "stun": "zzz"
        case "shield": "shield.fill"
        case "charge", "energy": "bolt.fill"
        case "lore": "book.fill"
        case "time": "hourglass"
        case "oil": "drop.fill"
        case "finality": "xmark"
        default: nil
        }
        if let symbol { return PortalToken(id: name, symbol: symbol, text: amount, tone: name == "stun" || name == "finality" ? .harm : .other) }
        return PortalToken(id: name, text: name.prefix(1).uppercased() + (amount ?? ""), tone: .other)
    }
}

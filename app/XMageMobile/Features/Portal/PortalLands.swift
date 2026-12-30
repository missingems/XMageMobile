import Foundation

nonisolated enum PortalLands {
    static let slots = 6

    static func items(_ lands: [Card], mine: Bool = true, outline: (Card) -> PortalOutline?, hosts: Set<String>) -> [PortalLandItem] {
        func separate(_ card: Card) -> String {
            let counters = card.counters.map { "\($0.name)\($0.count)" }.joined()
            return "\(counters)|\(hosts.contains(card.id) ? card.id : "")"
        }
        func build(apart: Bool) -> [PortalLandItem] {
            var keys: [String] = []
            var groups: [String: [Card]] = [:]
            for land in lands {
                let key = "\(mine ? "" : "their ")\(land.faceDown ? land.id : land.name)|\(apart ? separate(land) : "")"
                if groups[key] == nil { keys.append(key) }
                groups[key, default: []].append(land)
            }
            return keys.compactMap { key in
                guard let cards = groups[key], let first = cards.first else { return nil }
                let ordered = cards.filter { !$0.isTapped } + cards.filter(\.isTapped)
                return PortalLandItem(id: key, name: first.name, art: PortalArt(first), mana: PortalMana.kinds(of: first),
                                      cardIds: ordered.map(\.id), total: cards.count, ready: cards.filter { !$0.isTapped }.count,
                                      outline: ordered.lazy.compactMap(outline).first)
            }
        }
        let split = build(apart: true)
        return split.count <= slots ? split : build(apart: false)
    }

    static func column(count: Int, mine: Bool) -> (ups: [CGFloat], width: CGFloat) {
        guard count > 0 else { return ([], 102) }
        let room: CGFloat = mine ? 335 : 296
        let pitch: CGFloat = count <= 3 ? 94 : min(94, room / CGFloat(count - 1))
        let top: CGFloat = mine ? (count <= 3 ? -38 : -245 + pitch * CGFloat(count - 1)) : 466
        return ((0..<count).map { top - pitch * CGFloat($0) }, min(102, pitch * 1.1))
    }
}

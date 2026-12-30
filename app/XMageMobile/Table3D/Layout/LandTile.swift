nonisolated enum LandTile {
    static let width: Float = 0.5
    static let depth: Float = 0.6
    static let thickness: Float = 0.06
    static let shownInPile = 4
    static let pileStep: Float = 0.1
    static let spacing: Float = 0.1

    static func key(_ card: Card, ownerId: String) -> String {
        "\(ownerId)|\(card.name)"
    }

    static func piles(_ lands: [Card], openName: String?, separate: (Card) -> Bool) -> [[Card]] {
        var names: [String] = []
        var groups: [String: [Card]] = [:]
        for land in lands {
            if groups[land.name] == nil { names.append(land.name) }
            groups[land.name, default: []].append(land)
        }
        return names.flatMap { name -> [[Card]] in
            let cards = groups[name] ?? []
            if name == openName || cards.contains(where: separate) { return cards.map { [$0] } }
            return [cards.filter { !$0.isTapped }, cards.filter(\.isTapped)].filter { !$0.isEmpty }
        }
    }

    static func width(of pile: [Card]) -> Float {
        width + pileStep * Float(min(pile.count, shownInPile) - 1)
    }

    static func fit(_ piles: [[Card]], width available: Float) -> (starts: [Float], scale: Float) {
        guard !piles.isEmpty else { return ([], 1) }
        let widths = piles.map(width(of:))
        let total = widths.reduce(0, +) + spacing * Float(piles.count - 1)
        let scale = max(0.66, min(1, available / total))
        let last = widths[widths.count - 1]
        let run = total - last
        let squeeze = run > 0 ? min(1, (available / scale - last) / run) : 1
        var x = -(run * squeeze + last) / 2
        var starts: [Float] = []
        for pileWidth in widths {
            starts.append((x + width / 2) * scale)
            x += (pileWidth + spacing) * squeeze
        }
        return (starts, scale)
    }
}

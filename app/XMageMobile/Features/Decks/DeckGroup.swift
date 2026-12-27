nonisolated struct DeckGroup: Identifiable, Sendable {
    let title: String
    let lines: [DeckLine]

    var id: String { title }
    var count: Int { lines.reduce(0) { $0 + $1.count } }

    static func groups(_ list: DeckList, facts: [String: CardFacts]) -> [DeckGroup] {
        let kinds = [("Creature", "Creatures"), ("Planeswalker", "Planeswalkers"), ("Instant", "Instants"), ("Sorcery", "Sorceries"),
                     ("Artifact", "Artifacts"), ("Enchantment", "Enchantments"), ("Battle", "Battles"), ("Land", "Lands")]
        var buckets: [String: [DeckLine]] = [:]
        for line in list.main {
            let type = facts[line.frontName]?.typeLine.components(separatedBy: " // ")[0]
            let title = type.flatMap { type in
                type.contains("Land") ? "Lands" : kinds.first { type.contains($0.0) }?.1
            } ?? "Cards"
            buckets[title, default: []].append(line)
        }
        let order = ["Commander"] + kinds.map(\.1) + ["Cards", "Sideboard"]
        buckets["Commander"] = list.commanders.isEmpty ? nil : list.commanders
        buckets["Sideboard"] = list.side.isEmpty ? nil : list.side
        return order.compactMap { title in
            guard let lines = buckets[title] else { return nil }
            return DeckGroup(title: title, lines: lines.sorted {
                let left = facts[$0.frontName]?.manaValue ?? 0
                let right = facts[$1.frontName]?.manaValue ?? 0
                return left != right ? left < right : $0.name < $1.name
            })
        }
    }
}

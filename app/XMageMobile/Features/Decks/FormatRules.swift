import Foundation

nonisolated struct FormatRules: Hashable, Sendable {
    static let pinned = ["Variant Magic - Commander", "Constructed - Standard", "Constructed - Pioneer", "Constructed - Modern",
                         "Constructed - Legacy", "Constructed - Vintage", "Constructed - Pauper"]

    var minimum = 60
    var isExact = false
    var copies: Int? = 4
    var sideboard: Int? = 15
    var needsCommander = false
    var legality: String?
    var isComplete = true

    static func isCommander(_ format: String) -> Bool {
        let name = OnlineTable.formatName(format)
        return ["Commander", "Brawl", "Oathbreaker", "Tiny Leaders"].contains(where: name.contains)
    }

    static func rules(for format: String) -> FormatRules {
        let name = OnlineTable.formatName(format)
        let commander = FormatRules(minimum: 100, isExact: true, copies: 1, sideboard: nil, needsCommander: true)
        switch name {
        case "Standard", "Pioneer", "Modern", "Legacy", "Vintage", "Pauper", "Historic", "Premodern":
            return FormatRules(legality: name.lowercased())
        case "Commander": return commander.with("commander")
        case "Duel Commander": return commander.with("duel")
        case "Freeform Unlimited", "Freeform Unlimited Commander":
            return FormatRules(minimum: 0, copies: nil, sideboard: nil)
        case "Freeform":
            return FormatRules(minimum: 40, copies: nil, sideboard: nil)
        case "Freeform Commander", "MTGO 1v1 Commander", "Centurion Commander", "Penny Dreadful Commander":
            var rules = commander
            rules.isComplete = false
            return rules
        default:
            return FormatRules(minimum: 0, copies: nil, sideboard: nil, isComplete: false)
        }
    }

    private func with(_ legality: String) -> FormatRules {
        var copy = self
        copy.legality = legality
        return copy
    }

    var needsFacts: Bool { legality != nil || copies != nil }

    func check(_ list: DeckList, facts: [String: CardFacts]) -> DeckVerdict {
        guard !list.lines.isEmpty else { return .illegal("No cards") }
        let mayHaveCompanion = needsCommander && list.commanders.count > 1 && list.count == minimum + 1
        if list.count < minimum || (isExact && list.count > minimum && !mayHaveCompanion && !list.hasOpenSize) { return .illegal("\(list.count) of \(minimum) cards") }
        let side = list.side.reduce(0) { $0 + $1.count }
        if let sideboard, side > sideboard { return .illegal("\(side) of \(sideboard) sideboard cards") }
        if needsCommander, list.commanders.isEmpty { return .illegal("No commander") }
        if let problem = copyProblem(list, facts) { return .illegal(problem) }
        if let problem = cardProblem(list, facts) { return .illegal(problem) }
        if let problem = colorProblem(list, facts) { return .illegal(problem) }
        let isKnown = !needsFacts || list.lines.allSatisfy { line in
            guard let fact = facts[line.frontName] else { return false }
            return legality.map { fact.legalities?[$0] != nil } ?? true
        }
        return isComplete && isKnown && !mayHaveCompanion && !hasOpenRules(list) ? .legal : .unknown
    }

    private func copyProblem(_ list: DeckList, _ facts: [String: CardFacts]) -> String? {
        guard let copies else { return nil }
        let counts = Dictionary(list.lines.map { ($0.frontName, $0.count) }, uniquingKeysWith: +)
        for (name, count) in counts.sorted(by: { $0.key < $1.key }) where count > copies {
            guard let fact = facts[name], !fact.typeLine.hasPrefix("Basic ") else { continue }
            let allowed = Self.exceptions[name] ?? copies
            if count > allowed { return "\(count) copies of \(name)" }
        }
        return nil
    }

    private func cardProblem(_ list: DeckList, _ facts: [String: CardFacts]) -> String? {
        guard let legality else { return nil }
        let counts = Dictionary(list.lines.map { ($0.frontName, $0.count) }, uniquingKeysWith: +)
        var problems: [String] = []
        for (name, count) in counts.sorted(by: { $0.key < $1.key }) {
            switch facts[name]?.legalities?[legality] {
            case "banned": problems.append("\(name) is banned")
            case "not_legal": problems.append("\(name) isn’t allowed")
            case "restricted" where count > 1: problems.append("\(count) copies of \(name)")
            default: break
            }
        }
        return problems.count > 1 ? "\(problems.count) cards not allowed" : problems.first
    }

    private func colorProblem(_ list: DeckList, _ facts: [String: CardFacts]) -> String? {
        guard needsCommander, !hasOpenRules(list) else { return nil }
        let leaders = list.commanders.compactMap { facts[$0.frontName] }
        guard leaders.count == list.commanders.count else { return nil }
        let identity = Set(leaders.flatMap(\.colorIdentity))
        let stray = list.main.first { !(facts[$0.frontName].map { Set($0.colorIdentity).isSubset(of: identity) } ?? true) }
        return stray.map { "\($0.frontName) is off-colour" }
    }

    private func hasOpenRules(_ list: DeckList) -> Bool {
        list.hasOpenSize || list.commanders.contains { Self.openLeaders.contains($0.frontName) }
    }

    private static let openLeaders: Set = [
        "The Prismatic Piper", "Faceless One", "Grizzlegom, Hurloon Hero", "Maular, the Next Evolution", "Seluma, Light of Aysen",
        "The Everforger", "Tolabow, Loch Rascal", "Valko Indorian"
    ]

    private static let exceptions: [String: Int] = [
        "Seven Dwarves": 7, "Nazgûl": 9, "Cid, Timeless Artificer": .max, "Dragon's Approach": .max, "Hare Apparent": .max,
        "Persistent Petitioners": .max, "Rat Colony": .max, "Relentless Rats": .max, "Shadowborn Apostle": .max,
        "Slime Against Humanity": .max, "Sphinx's Approach": .max, "Tempest Hawk": .max, "Templar Knight": .max
    ]
}

import Observation

@Observable
final class DeckChecker {
    static let shared = DeckChecker()

    private struct Key: Hashable {
        let deck: String
        let format: String
    }

    private struct Result {
        let list: DeckList
        let verdict: DeckVerdict
    }

    private var results: [Key: Result] = [:]

    func verdict(_ deck: String, in format: String) -> DeckVerdict? {
        guard let result = results[Key(deck: deck, format: format)], result.list == DeckShelf.shared.list(deck) else { return nil }
        return result.verdict
    }

    func isPlayable(_ deck: String, in format: String) -> Bool {
        switch verdict(deck, in: format) {
        case .legal, .unknown: true
        case .illegal, nil: false
        }
    }

    @discardableResult
    func check(_ deck: String, in format: String) async -> DeckVerdict {
        if let known = verdict(deck, in: format), known != .unknown { return known }
        guard let list = DeckShelf.shared.list(deck) else { return .illegal("This deck can’t be read") }
        let rules = FormatRules.rules(for: format)
        let quick = rules.check(list, facts: [:])
        if quick.problem != nil || !rules.needsFacts {
            store(quick, list, deck, format)
            return quick
        }
        let facts = await CardFactsStore.shared.facts(for: list.lines.map(\.frontName))
        guard !Task.isCancelled else { return .unknown }
        let verdict = rules.check(list, facts: facts)
        store(verdict, list, deck, format)
        return verdict
    }

    func reject(_ deck: String, in format: String, reason: String) {
        guard let list = DeckShelf.shared.list(deck) else { return }
        store(.illegal(reason), list, deck, format)
    }

    func computerDecks(_ count: Int, format: String) async -> [String] {
        guard count > 0, FormatRules.rules(for: format).legality != nil else { return [] }
        var picks: [String] = []
        for deck in DeckShelf.shared.samples(for: format).shuffled().prefix(8) where picks.count < count {
            if await check(deck.id, in: format) == .legal { picks.append(deck.id) }
        }
        return picks
    }

    private func store(_ verdict: DeckVerdict, _ list: DeckList, _ deck: String, _ format: String) {
        results[Key(deck: deck, format: format)] = Result(list: list, verdict: verdict)
    }
}

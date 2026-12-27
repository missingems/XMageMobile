import Foundation

nonisolated struct SideboardSession: Identifiable, Hashable, Sendable {
    let id = UUID()
    let deckName: String
    let main: [DeckCard]
    let sideboard: [DeckCard]
    var deadline: Date
    let previousGame: GameResult?

    var mainCount: Int { main.reduce(0) { $0 + $1.count } }

    func holdsSameCards(main: [DeckCard], sideboard: [DeckCard]) -> Bool {
        Self.totals(self.main + self.sideboard) == Self.totals(main + sideboard)
    }

    private static func totals(_ cards: [DeckCard]) -> [String: Int] {
        Dictionary(cards.map { ($0.id, $0.count) }, uniquingKeysWith: +)
    }
}

import Foundation

nonisolated struct ComputerGameSetup: Hashable, Sendable {
    var deck: DeckChoice = .random
    var gameType: GameType = .duel
    var opponents = 1
    var opponentDecks: [String] = []

    var fields: [String: Any] {
        var fields = deck.fields
        fields["gameType"] = gameType.name
        fields["opponents"] = opponents
        if !opponentDecks.isEmpty {
            fields["opponentDecks"] = opponentDecks
            fields["opponentDeck"] = opponentDecks[0]
        }
        return fields
    }
}

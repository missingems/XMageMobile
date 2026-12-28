import Foundation

nonisolated struct TableSetup: Hashable, Sendable {
    var deck: DeckChoice = .random
    var gameType: GameType = .duel
    var deckType: String?
    var name: String?
    var password: String?
    var seats = 2
    var computers = 0
    var computerDecks: [String] = []
    var bestOf = 1
    var rated = false
    var startsWhenFull = false

    var fields: [String: Any] {
        var fields = deck.fields
        fields["gameType"] = gameType.name
        fields["seats"] = seats
        fields["bestOf"] = bestOf
        fields["rated"] = rated
        fields["autoStart"] = startsWhenFull
        if computers > 0 { fields["computers"] = computers }
        if !computerDecks.isEmpty { fields["computerDecks"] = computerDecks }
        if let deckType { fields["deckType"] = deckType }
        if let name { fields["name"] = name }
        if let password { fields["password"] = password }
        return fields
    }
}

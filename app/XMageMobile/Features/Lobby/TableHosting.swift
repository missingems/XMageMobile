import Foundation

extension GameStore {
    var commanderType: GameType {
        gameTypes.first { $0.commander && $0.maxPlayers > 2 } ?? .commander
    }

    var commanderDuelType: GameType {
        gameTypes.first { $0.commander && $0.maxPlayers == 2 } ?? .commanderDuel
    }

    var duelType: GameType {
        gameTypes.first { !$0.commander && $0.maxPlayers == 2 } ?? .duel
    }

    func defaultFormat(commander: Bool) -> String? {
        guard !deckTypes.isEmpty else { return nil }
        if commander {
            return deckTypes.first { OnlineTable.formatName($0) == "Commander" }
                ?? deckTypes.first { $0.localizedStandardContains("Commander") }
        }
        return deckTypes.first { $0.localizedStandardContains("Freeform Unlimited") } ?? deckTypes.first
    }
}

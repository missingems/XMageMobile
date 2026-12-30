import Foundation

nonisolated struct MatchStats: Hashable, Sendable {
    var turns = 0
    var bestCreature: Card?
    var lifeTaken = 0
    var eliminated: [String] = []

    mutating func record(_ state: GameState, previous: GameState?) {
        turns = max(turns, state.turn)
        for creature in state.me?.creatures ?? [] where Self.strength(creature) > bestCreature.map(Self.strength) ?? -1 {
            bestCreature = creature
        }
        for player in state.players {
            if !player.isYou, let before = previous?.player(withId: player.id), before.life > player.life {
                lifeTaken += before.life - player.life
            }
            if player.hasLeft, !eliminated.contains(player.name) {
                eliminated.append(player.name)
            }
        }
    }

    static func strength(_ card: Card) -> Int {
        (card.power.flatMap(Int.init) ?? 0) + (card.toughness.flatMap(Int.init) ?? 0)
    }
}

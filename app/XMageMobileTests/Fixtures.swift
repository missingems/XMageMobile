import CoreGraphics
@testable import XMage

enum Fixtures {
    static let cover = TableViewport(size: CGSize(width: 678, height: 466))
    static let inner = TableViewport(size: CGSize(width: 951, height: 669))
    static let air = TableViewport(size: CGSize(width: 912, height: 420), insetLeading: 62, insetTrailing: 62)
    static let viewports = [cover, inner, air]

    static func card(_ id: String, _ types: [String], tapped: Bool = false, name: String? = nil) -> Card {
        var card = Card(id: id, name: name ?? id)
        card.types = types
        card.tapped = tapped
        return card
    }

    static func player(_ id: String, you: Bool = false, battlefield: [Card] = [], graveyard: [Card] = [], life: Int = 20) -> Player {
        Player(id: id, name: id, life: life, libraryCount: 40, handCount: 3, isYou: you, isActive: you, hasPriority: you,
               hasLeft: false, isMonarch: false, choosable: false, manaPool: ManaPool(), counters: [], battlefield: battlefield,
               graveyard: graveyard, exile: [], command: [], companion: [])
    }

    static func state(_ players: [Player], hand: [Card] = [], stack: [Card] = [], combat: [CombatGroup] = [], turn: Int = 1) -> GameState {
        GameState(gameId: "g", turn: turn, phase: nil, step: "PRECOMBAT_MAIN", activePlayerId: players.first?.id, isPlayer: true,
                  priorityPlayerId: players.first?.id, players: players, hand: hand, stack: stack, combat: combat, revealed: nil)
    }

    static func crowd(_ prefix: String, _ count: Int) -> [Card] {
        (0..<count).map { index in
            let types = index % 3 == 0 ? ["Land"] : index % 3 == 1 ? ["Creature"] : ["Artifact"]
            return card("\(prefix)\(index)", types, tapped: index % 4 == 0, name: index % 3 == 0 ? "Swamp" : "\(prefix)\(index)")
        }
    }
}

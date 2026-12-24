#if DEBUG
enum SampleCards {
    static func card(_ id: String, _ name: String, _ types: [String], _ colors: [String] = [], pt: (String, String)? = nil,
                     tapped: Bool = false, sick: Bool = false, playable: Bool = false, choosable: Bool = false,
                     cost: String? = nil, rules: [String] = []) -> Card {
        var card = Card(id: id, name: name)
        card.types = types
        card.colors = colors
        card.typeLine = types.joined(separator: " ")
        card.power = pt?.0
        card.toughness = pt?.1
        card.tapped = tapped
        card.summoningSick = sick
        card.playable = playable
        card.choosable = choosable
        card.manaCost = cost
        card.rules = rules
        return card
    }

    static func land(_ id: String, _ name: String, tapped: Bool = false, playable: Bool = false) -> Card {
        card(id, name, ["Land"], tapped: tapped, playable: playable)
    }

    static func creature(_ id: String, _ name: String, _ color: String, _ power: Int, _ toughness: Int,
                         tapped: Bool = false, sick: Bool = false) -> Card {
        card(id, name, ["Creature"], [color], pt: ("\(power)", "\(toughness)"), tapped: tapped, sick: sick)
    }

    static func player(_ id: String, _ name: String, life: Int, you: Bool = false, active: Bool = false, hand: Int = 4,
                       battlefield: [Card], graveyard: [Card] = [], exile: [Card] = []) -> Player {
        Player(id: id, name: name, life: life, libraryCount: 41, handCount: hand, isYou: you, isActive: active,
               hasPriority: you, hasLeft: false, isMonarch: false, choosable: false, manaPool: ManaPool(), counters: [],
               battlefield: battlefield, graveyard: graveyard, exile: exile, command: [], companion: [])
    }
}
#endif

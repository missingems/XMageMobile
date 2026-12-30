#if DEBUG
enum SampleStates {
    private typealias S = SampleCards

    static func game(_ players: [Player], hand: [Card], stack: [Card] = [], combat: [CombatGroup] = [], step: GameStep = .PRECOMBAT_MAIN,
                     active: String = "me", turn: Int = 5, commander: Bool = false) -> GameState {
        var state = GameState(gameId: "sample", turn: turn, phase: step.rawValue, step: step.rawValue, activePlayerId: active,
                              isPlayer: true, priorityPlayerId: "me", players: players, hand: hand, stack: stack,
                              combat: combat, revealed: nil)
        state.players = players.map { player in
            var copy = player
            copy.isActive = player.id == active
            return copy
        }
        state.commander = commander
        return state
    }

    static var myBoard: [Card] {
        var pride = S.creature("m-pride", "Ocelot Pride", "W", 2, 2)
        pride.counters = [Counter(name: "+1/+1", count: 1)]
        var hurt = S.creature("m-sheoldred", "Sheoldred, the Apocalypse", "B", 4, 5)
        hurt.damage = 2
        hurt.rules = ["Deathtouch"]
        pride.rules = ["First strike, lifelink"]
        var angel = S.creature("m-angel", "Resplendent Angel", "W", 3, 3)
        angel.rules = ["Flying"]
        return [
            hurt, pride,
            S.creature("m-bowmasters", "Orcish Bowmasters", "B", 1, 1, tapped: true),
            angel,
            S.card("m-necro", "Necropotence", ["Enchantment"], ["B"]),
            S.land("m-swamp1", "Swamp"), S.land("m-swamp2", "Swamp"), S.land("m-swamp3", "Swamp", tapped: true),
            S.land("m-plains1", "Plains"), S.land("m-urborg", "Urborg, Tomb of Yawgmoth"),
        ]
    }

    static var theirBoard: [Card] {
        var chandra = S.card("o-chandra", "Chandra, Torch of Defiance", ["Planeswalker"], ["R"])
        chandra.loyalty = "4"
        return [
            S.creature("o-ragavan", "Ragavan, Nimble Pilferer", "R", 2, 1, tapped: true),
            S.creature("o-guide", "Guide of Souls", "W", 1, 2),
            S.creature("o-goblin", "Goblin Guide", "R", 2, 2),
            chandra,
            S.land("o-mountain1", "Mountain", tapped: true), S.land("o-mountain2", "Mountain", tapped: true),
            S.land("o-mountain3", "Mountain"), S.land("o-plains", "Plains"), S.land("o-foundry", "Sacred Foundry", tapped: true),
        ]
    }

    static var myHand: [Card] {
        [
            S.card("h-push", "Fatal Push", ["Instant"], ["B"], playable: true, cost: "{B}"),
            S.card("h-seize", "Thoughtseize", ["Sorcery"], ["B"], cost: "{B}"),
            S.card("h-liliana", "Liliana of the Veil", ["Planeswalker"], ["B"], cost: "{1}{B}{B}"),
            S.card("h-grief", "Grief", ["Creature"], ["B"], pt: ("3", "2"), cost: "{2}{B}{B}"),
            S.card("h-bowmasters", "Orcish Bowmasters", ["Creature"], ["B"], pt: ("1", "1"), playable: true, cost: "{1}{B}"),
            S.land("h-swamp", "Swamp", playable: true),
        ]
    }

    static var me: Player {
        S.player("me", "Planeswalker", life: 18, you: true, hand: 6, battlefield: myBoard,
                 graveyard: [S.card("m-g1", "Fatal Push", ["Instant"], ["B"])],
                 exile: [S.card("m-x1", "Lightning Helix", ["Instant"], ["R", "W"])])
    }

    static var them: Player {
        S.player("them", "Mila", life: 14, battlefield: theirBoard,
                 graveyard: [S.card("o-g1", "Boros Charm", ["Instant"], ["R", "W"]), S.card("o-g2", "Lightning Bolt", ["Instant"], ["R"])])
    }

    static var duel: GameState { game([me, them], hand: myHand) }

    static var empty: GameState {
        game([S.player("me", "Planeswalker", life: 20, you: true, hand: 7, battlefield: []),
              S.player("them", "Mila", life: 20, hand: 7, battlefield: [])], hand: myHand, turn: 1)
    }

    static var attack: GameState {
        var mine = me
        mine.battlefield = mine.battlefield.map { card in
            var copy = card
            if card.isCreature, !card.isTapped { copy.choosable = true }
            return copy
        }
        let combat = [CombatGroup(attackerIds: ["m-sheoldred"], blockerIds: [], defenderId: "them", defenderName: "Mila", blocked: false),
                      CombatGroup(attackerIds: ["m-angel"], blockerIds: [], defenderId: "o-chandra", defenderName: "Chandra", blocked: false)]
        return game([mine, them], hand: myHand, combat: combat, step: .DECLARE_ATTACKERS)
    }

    static var block: GameState {
        var mine = me
        mine.battlefield = mine.battlefield.map { card in
            var copy = card
            if card.isCreature, !card.isTapped { copy.choosable = true }
            return copy
        }
        let combat = [CombatGroup(attackerIds: ["o-goblin"], blockerIds: ["m-pride"], defenderId: "me", defenderName: "Planeswalker", blocked: true),
                      CombatGroup(attackerIds: ["o-guide"], blockerIds: [], defenderId: "me", defenderName: "Planeswalker", blocked: false)]
        return game([mine, them], hand: myHand, combat: combat, step: .DECLARE_BLOCKERS, active: "them")
    }

    static var stacked: GameState {
        var bolt = S.card("s-bolt", "Lightning Bolt", ["Instant"], ["R"])
        bolt.controllerId = "them"
        bolt.targetIds = ["m-sheoldred"]
        var push = S.card("s-push", "Fatal Push", ["Instant"], ["B"])
        push.controllerId = "me"
        push.targetIds = ["o-ragavan"]
        var helix = S.card("s-helix", "Lightning Helix", ["Instant"], ["R", "W"])
        helix.controllerId = "them"
        helix.targetIds = ["me"]
        return game([me, them], hand: myHand, stack: [helix, push, bolt], active: "them")
    }

    private static let pool: [(String, String, Int, Int)] = [
        ("Goblin Guide", "R", 2, 2), ("Llanowar Elves", "G", 1, 1), ("Serra Angel", "W", 4, 4), ("Snapcaster Mage", "U", 2, 1),
        ("Tarmogoyf", "G", 4, 5), ("Young Pyromancer", "R", 2, 1), ("Thalia, Guardian of Thraben", "W", 2, 1),
        ("Delver of Secrets", "U", 1, 1), ("Gravecrawler", "B", 2, 1), ("Birds of Paradise", "G", 0, 1),
        ("Monastery Swiftspear", "R", 1, 2), ("Vampire Nighthawk", "B", 2, 3),
    ]

    private static let rules = ["Goblin Guide": ["Haste"], "Serra Angel": ["Flying", "Vigilance"], "Birds of Paradise": ["Flying"],
                                "Thalia, Guardian of Thraben": ["First strike"], "Monastery Swiftspear": ["Haste", "Prowess"],
                                "Vampire Nighthawk": ["Flying", "Deathtouch", "Lifelink"], "Snapcaster Mage": ["Flash"]]
    private static let relics = ["Sol Ring", "Arcane Signet", "Rhystic Study", "Smothering Tithe", "Skullclamp", "Oblivion Ring"]
    private static let lands = ["Plains", "Island", "Swamp", "Mountain", "Forest"]

    static func crowd(_ prefix: String, creatures: Int, others: Int, landCount: Int) -> [Card] {
        var cards: [Card] = []
        for index in 0..<creatures {
            let (name, color, power, toughness) = pool[(index + prefix.count) % pool.count]
            var creature = S.creature("\(prefix)-c\(index)", name, color, power, toughness, tapped: index % 5 == 3)
            creature.rules = rules[name] ?? []
            cards.append(creature)
        }
        for index in 0..<others {
            cards.append(S.card("\(prefix)-o\(index)", relics[index % relics.count], ["Artifact"], []))
        }
        for index in 0..<landCount {
            cards.append(S.land("\(prefix)-l\(index)", lands[index % (prefix == "me" ? 3 : 5)], tapped: index % 4 == 1))
        }
        return cards
    }

    static var busy: GameState {
        var mine = me
        mine.battlefield = crowd("me", creatures: 11, others: 4, landCount: 11)
        var theirs = them
        theirs.battlefield = crowd("them", creatures: 10, others: 4, landCount: 9)
        return game([mine, theirs], hand: myHand + [S.land("h-2", "Plains"), S.card("h-3", "Wrath of God", ["Sorcery"], ["W"]),
                                                    S.card("h-4", "Counterspell", ["Instant"], ["U"])], turn: 12)
    }

    static var clash: GameState {
        var state = commander(opponents: 3)
        let ids = state.players.map { $0.creatures.map(\.id) }
        state.combat = [CombatGroup(attackerIds: [ids[1][0]], blockerIds: [ids[0][0]], defenderId: "me", defenderName: "Planeswalker", blocked: true),
                        CombatGroup(attackerIds: [ids[1][1]], blockerIds: [], defenderId: "fourth", defenderName: "Ilse", blocked: false)]
        state.step = GameStep.DECLARE_BLOCKERS.rawValue
        state.activePlayerId = "them"
        for index in state.players.indices { state.players[index].isActive = index == 1 }
        return state
    }

    static var crammed: GameState {
        var state = commander(opponents: 3)
        for index in state.players.indices {
            let id = state.players[index].id
            state.players[index].battlefield = crowd(id, creatures: 9, others: 6, landCount: 14)
        }
        return state
    }

    static func commander(opponents: Int) -> GameState {
        func deck(_ id: String, _ name: String, _ set: String, casts: Int, damage: [CommanderDamage]) -> Commander {
            Commander(id: id, name: name, set: set, casts: casts, damage: damage)
        }
        var mine = me
        mine.life = 31
        mine.battlefield = crowd("me", creatures: 4, others: 2, landCount: 6)
        mine.commanders = [deck("cmd-me", "Atraxa, Praetors' Voice", "", casts: 1, damage: [CommanderDamage(playerId: "them", amount: 6)])]
        mine.command = [CommandObject(id: "cmd-me", name: "Atraxa, Praetors' Voice", playable: true)]
        mine.counters = [Counter(name: "poison", count: 3), Counter(name: "energy", count: 5)]
        var others = [them, S.player("third", "Bram", life: 27, hand: 3, battlefield: crowd("bram", creatures: 5, others: 2, landCount: 7)),
                      S.player("fourth", "Ilse", life: 8, hand: 1, battlefield: crowd("ilse-x", creatures: 3, others: 1, landCount: 5))]
        others = Array(others.prefix(opponents))
        others[0].life = 33
        others[0].commanders = [deck("cmd-them", "Krenko, Mob Boss", "", casts: 2, damage: [CommanderDamage(playerId: "me", amount: 17)])]
        others[0].command = [CommandObject(id: "cmd-them", name: "Krenko, Mob Boss")]
        others[0].isMonarch = true
        if others.count > 1 {
            others[1].commanders = [deck("cmd-third", "Meren of Clan Nel Toth", "", casts: 0, damage: [CommanderDamage(playerId: "me", amount: 4)])]
            others[1].command = [CommandObject(id: "cmd-third", name: "Meren of Clan Nel Toth")]
            others[1].hasInitiative = true
        }
        return game([mine] + others, hand: myHand, turn: 9, commander: true)
    }

    static var payingMana: GameState {
        var mine = me
        mine.battlefield = mine.battlefield.map { card in
            var copy = card
            if card.isLand, !card.isTapped { copy.playable = true }
            return copy
        }
        mine.manaPool.B = 1
        var spell = S.card("s-bowmasters", "Orcish Bowmasters", ["Creature"], ["B"], pt: ("1", "1"))
        spell.controllerId = "me"
        return game([mine, them], hand: myHand.filter { $0.id != "h-bowmasters" }, stack: [spell])
    }

    static var targeting: GameState {
        var bolt = S.card("s-push", "Fatal Push", ["Instant"], ["B"])
        bolt.controllerId = "me"
        return game([me, them], hand: myHand, stack: [bolt])
    }

    static var entering: GameState {
        var player = me
        var source = Card(id: "m-war", name: "Man-o'-War")
        source.set = "VIS"
        source.number = "37"
        source.types = ["Creature"]
        source.power = "2"
        source.toughness = "2"
        player.battlefield.append(source)
        var ability = Card(id: "s-etb", name: "Ability")
        ability.set = "VIS"
        ability.number = "37"
        ability.sourceId = "m-war"
        ability.sourceName = "Man-o'-War"
        ability.controllerId = "me"
        ability.rules = ["When Man-o'-War enters, return target creature to its owner's hand."]
        return game([player, them], hand: myHand, stack: [ability])
    }

    static var waiting: GameState {
        var state = game([me, them], hand: myHand, active: "them")
        state.priorityPlayerId = "them"
        return state
    }

    static var clocked: GameState {
        var mine = me
        mine.secondsLeft = 754
        mine.timerActive = true
        var theirs = them
        theirs.secondsLeft = 48
        theirs.timerActive = false
        return game([mine, theirs], hand: myHand)
    }

    static var full: GameState {
        var mine = me
        mine.life = 123
        var creatures = crowd("me", creatures: 12, others: 3, landCount: 0)
        var equipment = S.card("m-clamp", "Skullclamp", ["Artifact"], [])
        equipment.attachedTo = creatures[0].id
        var aura = S.card("m-aura", "Rancor", ["Enchantment"], ["G"])
        aura.attachedTo = creatures[0].id
        creatures[1].counters = [Counter(name: "+1/+1", count: 2), Counter(name: "stun", count: 1)]
        creatures[2].faceDown = true
        var token = S.creature("t-1", "Orc Army", "B", 1, 1)
        token.isToken = true
        var twin = token
        twin = S.creature("t-2", "Orc Army", "B", 1, 1)
        twin.isToken = true
        let names = ["Plains", "Island", "Swamp", "Mountain", "Forest", "Wastes"]
        let lands = names.enumerated().flatMap { index, name in
            (0...index % 3).map { S.land("me-land-\(name)\($0)", name, tapped: $0 == 1) }
        }
        mine.battlefield = creatures + [equipment, aura, token, twin] + lands
        var theirs = them
        theirs.life = -4
        theirs.battlefield = crowd("them", creatures: 11, others: 4, landCount: 10)
        theirs.counters = [Counter(name: "poison", count: 4)]
        return game([mine, theirs], hand: myHand + [S.land("h-2", "Plains"), S.card("h-3", "Wrath of God", ["Sorcery"], ["W"]),
                                                    S.card("h-4", "Counterspell", ["Instant"], ["U"])], turn: 12)
    }
}
#endif

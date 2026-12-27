#if DEBUG
enum SampleScriptSteps {
    private typealias S = SampleCards

    static var all: [SampleStep] {
        var steps: [SampleStep] = []
        var state = SampleStates.duel
        state.players[0].battlefield.removeAll { $0.id == "m-bowmasters" || $0.id == "m-angel" }
        state.players[1].battlefield.removeAll { $0.id == "o-guide" }
        let priority = SampleTable.duel.prompt
        func push(_ hold: Double = 1, prompt: Prompt? = priority) {
            steps.append(SampleStep(state: state, prompt: prompt, hold: hold))
        }
        push()

        state.hand.append(S.card("h-draw", "Sheoldred's Edict", ["Instant"], ["B"], playable: true, cost: "{1}{B}"))
        state.players[0].libraryCount -= 1
        state.players[0].handCount += 1
        push()

        state.hand.removeAll { $0.id == "h-swamp" }
        state.players[0].battlefield.append(S.land("h-swamp", "Swamp"))
        push()

        state.hand.removeAll { $0.id == "h-grief" }
        var spell = S.card("x-grief", "Grief", ["Creature"], ["B"], pt: ("5", "4"))
        spell.sourceId = "h-grief"
        spell.controllerId = "me"
        state.stack = [spell]
        for index in state.players[0].battlefield.indices where ["m-swamp1", "m-swamp2"].contains(state.players[0].battlefield[index].id) {
            state.players[0].battlefield[index].tapped = true
        }
        push(1.1)

        state.stack = []
        state.players[0].battlefield.append(S.creature("h-grief", "Grief", "B", 5, 4, sick: true))
        push(1.4)

        var token = S.creature("t-orc", "Orc Army", "B", 1, 1, sick: true)
        token.isToken = true
        state.players[0].battlefield.append(token)
        push()

        state.step = GameStep.DECLARE_ATTACKERS.rawValue
        for index in state.players[0].battlefield.indices where state.players[0].battlefield[index].id == "m-sheoldred" {
            state.players[0].battlefield[index].tapped = true
        }
        state.combat = [CombatGroup(attackerIds: ["m-sheoldred"], blockerIds: [], defenderId: "them", defenderName: "Mila", blocked: false),
                        CombatGroup(attackerIds: ["m-pride"], blockerIds: [], defenderId: "them", defenderName: "Mila", blocked: false)]
        push(1.2, prompt: SampleTable.attack.prompt)

        state.step = GameStep.DECLARE_BLOCKERS.rawValue
        state.combat[1] = CombatGroup(attackerIds: ["m-pride"], blockerIds: ["o-goblin"], defenderId: "them", defenderName: "Mila", blocked: true)
        push(1.2)

        state.step = GameStep.COMBAT_DAMAGE.rawValue
        state.players[1].life -= 4
        for index in state.players[1].battlefield.indices where state.players[1].battlefield[index].id == "o-goblin" {
            state.players[1].battlefield[index].damage = 2
        }
        push(0.9, prompt: nil)

        state.combat = []
        state.players[1].battlefield.removeAll { $0.id == "o-goblin" }
        state.players[1].graveyard.append(S.creature("o-goblin", "Goblin Guide", "R", 2, 2))
        state.step = GameStep.POSTCOMBAT_MAIN.rawValue
        push(1.3)

        state.turn += 1
        state.activePlayerId = "them"
        state.players[0].isActive = false
        state.players[1].isActive = true
        state.step = GameStep.UPKEEP.rawValue
        for index in state.players[1].battlefield.indices { state.players[1].battlefield[index].tapped = false }
        push(1.2, prompt: nil)

        var bolt = S.card("s-bolt", "Lightning Bolt", ["Instant"], ["R"])
        bolt.controllerId = "them"
        bolt.targetIds = ["me"]
        state.stack = [bolt]
        state.players[1].handCount -= 1
        state.step = GameStep.PRECOMBAT_MAIN.rawValue
        push(1.2)

        state.stack = []
        state.players[1].graveyard.append(bolt)
        state.players[0].life -= 3
        push(1.2)

        state.players[1].life = 0
        steps.append(SampleStep(state: state, prompt: nil, hold: 0.6))
        steps.append(SampleStep(state: state, prompt: nil, hold: 3, result: GameResult(won: true, summary: "Mila’s life reached zero.")))
        return steps
    }
}
#endif

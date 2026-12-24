import Testing
@testable import XMage

struct DockActionsTests {
    private func select(_ mode: Prompt.Mode, special: String? = nil) -> Prompt {
        var prompt = Prompt(kind: .select, message: "")
        prompt.mode = mode
        prompt.specialLabel = special
        return prompt
    }

    @Test func attackButtonCountsAttackers() {
        let players = [Fixtures.player("me", you: true, battlefield: [Fixtures.card("a", ["Creature"])]), Fixtures.player("o")]
        let none = DockActions.make(prompt: select(.attack, special: "All attack"), mode: .attack, state: Fixtures.state(players))
        #expect(none.primary.title == "No Attacks")
        #expect(none.secondary.map(\.title) == ["All Attack"])
        #expect(none.secondary.first?.command == .special)
        let combat = [CombatGroup(attackerIds: ["a"], blockerIds: [], defenderId: "o", defenderName: "o", blocked: false)]
        let one = DockActions.make(prompt: select(.attack), mode: .attack, state: Fixtures.state(players, combat: combat))
        #expect(one.primary.title == "Attack with 1")
    }

    @Test func priorityButtonSaysWhatItDoes() {
        let players = [Fixtures.player("me", you: true), Fixtures.player("o")]
        #expect(DockActions.make(prompt: select(.priority), mode: .priority, state: Fixtures.state(players)).primary.title == "Next")
        let stacked = Fixtures.state(players, stack: [Fixtures.card("s", ["Instant"])])
        #expect(DockActions.make(prompt: select(.priority), mode: .priority, state: stacked).primary.title == "Resolve")
        #expect(DockActions.make(prompt: nil, mode: nil, state: stacked).primary.isEnabled == false)
    }
}

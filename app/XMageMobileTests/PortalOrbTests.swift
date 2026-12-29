import Foundation
import Testing
@testable import XMage

struct PortalOrbTests {
    private let players = [Fixtures.player("me", you: true, battlefield: [Fixtures.card("a", ["Creature"])]), Fixtures.player("o")]

    private func select(_ mode: Prompt.Mode) -> Prompt {
        var prompt = Prompt(kind: .select, message: "")
        prompt.mode = mode
        prompt.priority = mode == .priority
        return prompt
    }

    private func orb(_ prompt: Prompt?, state: GameState, skip: SkipTarget? = nil, isThinking: Bool = false,
                     isFanned: Bool = false, previous: PortalOrb = PortalOrb()) -> PortalOrb {
        PortalOrb.make(prompt: prompt, mode: prompt?.mode, state: state, skip: skip, isThinking: isThinking,
                       isFanned: isFanned, previous: previous)
    }

    @Test func priorityShowsThePhaseThenNext() {
        let state = Fixtures.state(players)
        let closed = orb(select(.priority), state: state)
        #expect(closed.word == "Main")
        #expect(closed.tap == .openFan)
        #expect(closed.sides.isEmpty)
        let open = orb(select(.priority), state: state, isFanned: true)
        #expect(open.word == "Next")
        #expect(open.tap == .run(.done))
    }

    @Test func aStackIsResolvedDirectly() {
        let state = Fixtures.state(players, stack: [Fixtures.card("s", ["Instant"])])
        let shown = orb(select(.priority), state: state)
        #expect(shown.word == "Resolve")
        #expect(shown.tap == .run(.done))
    }

    @Test func chosenAttackersTurnItAmber() {
        let combat = [CombatGroup(attackerIds: ["a"], blockerIds: [], defenderId: "o", defenderName: "o", blocked: false)]
        #expect(orb(select(.attack), state: Fixtures.state(players)).tone == .blue)
        #expect(orb(select(.attack), state: Fixtures.state(players, combat: combat)).tone == .amber)
    }

    @Test func payingOffersCancelAndUndo() {
        let shown = orb(Prompt(kind: .mana, message: ""), state: Fixtures.state(players))
        #expect(shown.tone == .quiet)
        #expect(shown.sides.map(\.title) == ["Cancel", "Undo"])
    }

    @Test func waitingHoldsTheWordThenThinks() {
        let state = Fixtures.state(players)
        let held = orb(nil, state: state, previous: orb(select(.priority), state: state))
        #expect(held.word == "Main")
        #expect(held.tap == .none)
        #expect(!held.isThinking)
        let thinking = orb(nil, state: state, isThinking: true)
        #expect(thinking.word == "Thinking")
        #expect(thinking.isThinking)
    }

    @Test func skippingCanBeCancelled() {
        let skip = SkipTarget(mine: false, phase: .upkeep, fromTurn: 1)
        let shown = orb(nil, state: Fixtures.state(players), skip: skip, isThinking: true)
        #expect(shown.word == "To Their Upkeep")
        #expect(shown.tap == .cancelSkip)
        #expect(shown.isThinking)
    }

    @Test(arguments: ["Main", "Next", "Resolve", "End Turn", "No Attacks", "Attack with 12", "No Blocks", "Block with 3",
                      "Pick a Target", "Pay Mana", "Choose…", "Their Main 2", "To Their Upkeep", "Thinking"])
    func wordsFitTwoShortLines(title: String) {
        let lines = PortalWords.lines(title).split(separator: "\n")
        #expect(lines.count <= 2)
        #expect(lines.allSatisfy { $0.count <= 9 })
        #expect(lines.joined(separator: " ") == title)
    }

    @Test func fanDimsWhatIsOver() {
        let entries = PortalFanEntry.entries(myTurn: true, now: .combat)
        #expect(entries.map(\.number) == [1, 2, 3, 4, 5, 6, nil])
        #expect(entries.filter(\.isPast).map(\.phase) == [.upkeep, .draw, .main])
        #expect(entries.filter(\.isNow).map(\.phase) == [.combat])
        #expect(entries.last?.title == "Their Turn")
        #expect(PortalFanEntry.entries(myTurn: false, now: .main).last?.title == "My Turn")
    }

    @Test func sandRunsDownThenTurnsOver() {
        #expect(PortalSandOrb.level(after: 0) == 1)
        #expect(abs(PortalSandOrb.level(after: 30) - 0.52) < 0.001)
        #expect(PortalSandOrb.level(after: 60.3) == 1)
        #expect(PortalSandOrb.level(after: 60.6 + 30) < 0.53)
    }
}

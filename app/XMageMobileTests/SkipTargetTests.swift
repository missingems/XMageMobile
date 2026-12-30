import Testing
@testable import XMage

struct SkipTargetTests {
    private let players = [Fixtures.player("me", you: true), Fixtures.player("o")]

    private var priority: Prompt {
        var prompt = Prompt(kind: .select, message: "")
        prompt.priority = true
        return prompt
    }

    private func state(_ step: String, turn: Int = 1, stack: [Card] = [], myTurn: Bool = true) -> GameState {
        var state = Fixtures.state(players, stack: stack, turn: turn)
        state.step = step
        state.activePlayerId = myTurn ? "me" : "o"
        return state
    }

    @Test func passesUntilThePhaseIsReached() {
        let target = SkipTarget(mine: true, phase: .main2, fromTurn: 1)
        #expect(target.answer(to: priority, mode: .priority, in: state("PRECOMBAT_MAIN")) == .pass)
        #expect(target.answer(to: priority, mode: .priority, in: state("POSTCOMBAT_MAIN")) == .stop)
        #expect(target.answer(to: priority, mode: .priority, in: state("END_TURN")) == .stop)
    }

    @Test func stopsForAnythingThatNeedsAnAnswer() {
        let target = SkipTarget(mine: false, phase: .upkeep, fromTurn: 1)
        #expect(target.answer(to: priority, mode: .priority, in: state("END_TURN", stack: [Fixtures.card("s", ["Instant"])])) == .stop)
        #expect(target.answer(to: Prompt(kind: .target, message: ""), mode: nil, in: state("END_TURN")) == .stop)
        #expect(target.answer(to: priority, mode: .block, in: state("END_TURN")) == .pass)
        #expect(target.answer(to: priority, mode: .priority, in: state("END_TURN", turn: 3)) == .stop)
    }

    @Test func neverRunsIntoATurnThatWasNotAskedFor() {
        let combat = SkipTarget(mine: false, phase: .combat, fromTurn: 2)
        #expect(combat.answer(to: priority, mode: .priority, in: state("UPKEEP", turn: 3, myTurn: true)) == .stop)
        let theirs = SkipTarget(mine: false, phase: .upkeep, fromTurn: 1)
        #expect(theirs.answer(to: priority, mode: .priority, in: state("UPKEEP", turn: 2, myTurn: true)) == .stop)
        #expect(theirs.answer(to: priority, mode: .priority, in: state("END_TURN", turn: 1, myTurn: true)) == .pass)
    }

    @Test func stopsOnlyForAttackersThatWereNotSeenYet() {
        var attacked = state("DECLARE_ATTACKERS", turn: 2, myTurn: false)
        attacked.combat = [CombatGroup(attackerIds: ["a"], blockerIds: [], defenderId: nil, defenderName: nil, blocked: false)]
        var target = SkipTarget(mine: true, phase: .main, fromTurn: 2)
        #expect(target.answer(to: priority, mode: .priority, in: attacked) == .stop)
        target.seenAttackers = ["a"]
        #expect(target.answer(to: priority, mode: .priority, in: attacked) == .pass)
    }

    @Test func passesARepeatedAttackQuestionOnlyOnce() {
        var target = SkipTarget(mine: true, phase: .main2, fromTurn: 1)
        #expect(target.answer(to: priority, mode: .attack, in: state("DECLARE_ATTACKERS")) == .pass)
        target.attackPassedOn = 1
        #expect(target.answer(to: priority, mode: .attack, in: state("DECLARE_ATTACKERS")) == .stop)
    }

    @Test func passingTheTurnAddsNoStopAndEndsWithTheTurn() {
        let pass = SkipTarget(mine: false, phase: .upkeep, fromTurn: 1, passesTurn: true)
        #expect(pass.stops(adding: .standard) == .standard)
        #expect(pass.answer(to: priority, mode: .priority, in: state("POSTCOMBAT_MAIN")) == .pass)
        #expect(pass.answer(to: priority, mode: .priority, in: state("END_TURN", turn: 2, myTurn: false)) == .stop)
        #expect(!pass.isOver(in: state("END_TURN")))
        #expect(pass.isOver(in: state("UPKEEP", turn: 2, myTurn: false)))
    }

    @Test func titleAndStopsFollowTheSide() {
        let theirs = SkipTarget(mine: false, phase: .draw, fromTurn: 1)
        #expect(theirs.title == "Their Draw")
        #expect(SkipTarget(mine: true, phase: .end, fromTurn: 1).title == "End")
        #expect(theirs.stops(adding: .standard).theirs.contains(.draw))
    }
}

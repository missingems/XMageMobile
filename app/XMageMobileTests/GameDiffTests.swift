import Testing
@testable import XMage

struct GameDiffTests {
    @Test func castingRenamesTheHandCardAndResolvingRenamesItBack() {
        var held = Fixtures.card("hand", ["Creature"], name: "Grief")
        var spell = Fixtures.card("spell", ["Creature"], name: "Grief")
        spell.sourceId = "hand"
        spell.controllerId = "me"
        let me = Fixtures.player("me", you: true)
        let before = Fixtures.state([me], hand: [held])
        let casting = Fixtures.state([me], stack: [spell])
        #expect(GameDiff.events(from: before, to: casting).contains(.renamed(from: "hand", to: "spell")))
        held = Fixtures.card("hand", ["Creature"], name: "Grief")
        let resolved = Fixtures.state([Fixtures.player("me", you: true, battlefield: [held])])
        let events = GameDiff.events(from: casting, to: resolved)
        #expect(events.contains(.renamed(from: "spell", to: "hand")))
        #expect(events.contains(.entered("hand", owner: "me", origin: .stack)))
    }

    @Test func deathDamageDrawLifeAndTurn() {
        var bear = Fixtures.card("bear", ["Creature"])
        let dead = Fixtures.card("dead", ["Creature"])
        let before = Fixtures.state([Fixtures.player("me", you: true, battlefield: [bear, dead])])
        bear.damage = 2
        let after = Fixtures.state([Fixtures.player("me", you: true, battlefield: [bear], graveyard: [dead], life: 17)],
                                   hand: [Fixtures.card("new", ["Instant"])], turn: 2)
        let events = GameDiff.events(from: before, to: after)
        #expect(events.contains(.left("dead", owner: "me", exit: .died)))
        #expect(events.contains(.damaged("bear", amount: 2)))
        #expect(events.contains(.drew("new")))
        #expect(events.contains(.life("me", delta: -3)))
        #expect(events.contains(.turn(mine: true, number: 2)))
    }

    @Test func identicalStatesMakeNoEvents() {
        let state = Fixtures.state([Fixtures.player("me", you: true, battlefield: Fixtures.crowd("c", 9))])
        #expect(GameDiff.events(from: state, to: state).isEmpty)
    }
}

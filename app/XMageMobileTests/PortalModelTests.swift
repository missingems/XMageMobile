import CoreGraphics
import Testing
@testable import XMage

@MainActor
struct PortalModelTests {
    private func update(_ model: PortalModel, _ state: GameState) {
        model.update(state: state, prompt: nil, skip: nil, clocks: [:])
    }

    private func state(life: Int = 20, id: Int?, battlefield: [Card] = [], graveyard: [Card] = []) -> GameState {
        var state = Fixtures.state([Fixtures.player("me", you: true, battlefield: battlefield, life: life), Fixtures.player("o", graveyard: graveyard)])
        state.stateId = id
        return state
    }

    @Test func aPileCardStaysOpenWhenTheTableUpdates() {
        let model = PortalModel()
        let card = Fixtures.card("dead", ["Creature"])
        update(model, state(id: 1, graveyard: [card]))
        model.inspected = card
        update(model, state(id: 2, graveyard: [card]))
        #expect(model.inspected?.id == "dead")
    }

    @Test func aTableCardClosesWhenItLeaves() {
        let model = PortalModel()
        let card = Fixtures.card("bear", ["Creature"])
        update(model, state(id: 1, battlefield: [card]))
        model.inspected = card
        update(model, state(id: 2))
        #expect(model.inspected == nil)
    }

    @Test func aNewSessionMayCountFromOneAgain() {
        let model = PortalModel()
        model.resize(CGSize(width: 951, height: 669))
        update(model, state(id: 500))
        update(model, state(life: 7, id: 3))
        #expect(model.me?.life == 20)
        update(model, state(id: nil))
        update(model, state(life: 7, id: 1))
        #expect(model.me?.life == 7)
    }
}

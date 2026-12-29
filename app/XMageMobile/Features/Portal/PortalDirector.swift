import Foundation

struct PortalDirector {
    private var sounds = SoundGate()

    mutating func run(_ events: [TableEvent], state: GameState, model: PortalModel) {
        for event in events {
            switch event {
            case .renamed:
                break
            case .drew:
                sounds.play(.cardDraw)
            case .cast:
                sounds.play(.spellCast, volume: 0.8)
            case let .entered(id, _, _):
                guard let card = state.card(withId: id) else { continue }
                if card.isLand, !card.isCreature {
                    sounds.play(.landCoin)
                    Haptics.light()
                } else {
                    let power = Int(card.power ?? "") ?? 0
                    sounds.play(power >= 5 ? .creatureLandBig : .creatureLand)
                    Haptics.thump(power >= 5 ? 1 : 0.65)
                }
            case let .left(_, _, exit):
                switch exit {
                case .died: sounds.play(.creatureDie)
                case .exiled: sounds.play(.spellResolve, volume: 0.6)
                case .shuffled: sounds.play(.shuffle)
                case .bounced, .resolved, .vanished: break
                }
            case let .damaged(id, amount):
                model.burst(at: id, amount: amount)
                sounds.play(amount >= 4 ? .hitBig : .hit)
                Haptics.thump(amount >= 4 ? 1 : 0.6)
            case let .life(id, delta):
                model.burst(at: id, amount: max(0, -delta))
                sounds.play(delta > 0 ? .lifeGain : .lifeLose)
                if delta < 0 { Haptics.thump(id == state.me?.id ? 1 : 0.5) }
            case .tapped:
                sounds.play(.tap, volume: 0.7)
            case let .untapped(count):
                sounds.play(count > 2 ? .untapAll : .tap, volume: 0.6)
            case .attacked:
                sounds.play(.attackSwing)
                Haptics.rigid(0.7)
            case .blocked:
                sounds.play(.cardPlace, volume: 0.8)
            case let .turn(mine, number):
                model.callTurn(TurnCall(mine: mine, name: state.player(withId: state.activePlayerId)?.name ?? "Opponent", number: number))
                sounds.play(mine ? .yourTurn : .opponentTurn)
                if mine { Haptics.success() }
            }
        }
    }
}

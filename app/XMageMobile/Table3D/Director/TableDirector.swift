import RealityKit
import SwiftUI

final class TableDirector {
    private let scene: TableScene
    private var sounds = SoundGate()

    init(scene: TableScene) {
        self.scene = scene
    }

    func run(_ layout: TableLayout, events: [TableEvent], state: GameState, animated: Bool, held: String?, model: TableModel) {
        scene.attach(nil)
        scene.setCamera(layout.camera, animated: animated)
        var lifts: [String: Float] = [:]
        var arrivals: [String: () -> Void] = [:]
        var exits: [String: (owner: String, exit: TableEvent.Exit)] = [:]

        for event in events {
            switch event {
            case let .renamed(from, to):
                scene.rename(from, to: to)
            case let .drew(id):
                guard let me = state.me, let library = layout.pieces[.library(me.id)] else { continue }
                scene.spawn(.card(id), at: Pose(position: library.position + [0, 0.3, 0], orientation: library.orientation * simd_quatf(angle: .pi, axis: [0, 0, 1]), scale: library.scale))
                lifts[id] = 2.2
                sounds.play(.cardDraw)
            case let .cast(id, controller):
                if scene.view(.card(id)) == nil, let controller, let seat = layout.seats[controller] {
                    scene.spawn(.card(id), at: Pose(position: seat.point(0, -1.2, 1), scale: 0.6))
                }
                lifts[id] = 1.5
                sounds.play(.spellCast, volume: 0.8)
            case let .entered(id, owner, origin):
                guard let placement = layout.pieces[.card(id)], let seat = layout.seats[owner] else { continue }
                switch origin {
                case .graveyard:
                    if let pile = layout.pieces[.graveyard(owner)] { scene.spawn(.card(id), at: Pose(pile)) }
                case .exile:
                    if let pile = layout.pieces[.exile(owner)] { scene.spawn(.card(id), at: Pose(pile)) }
                case .command:
                    if let pile = layout.pieces[.command(owner)] { scene.spawn(.card(id), at: Pose(pile)) }
                case .created:
                    scene.spawn(.card(id), at: Pose(position: placement.position + [0, 1.4, 0], orientation: placement.orientation, scale: placement.scale * 0.2))
                case .hidden, .library:
                    scene.spawn(.card(id), at: Pose(position: seat.point(0, -1.3, 1.1), orientation: placement.orientation, scale: placement.scale * 0.8))
                case .hand, .stack:
                    if scene.view(.card(id)) == nil {
                        scene.spawn(.card(id), at: Pose(position: placement.position + [0, 1.2, 0], orientation: placement.orientation, scale: placement.scale))
                    }
                }
                lifts[id] = placement.zone == .land ? 2 : 3.2
                let card = placement.card
                arrivals[id] = { [weak self] in self?.land(placement, card: card) }
            case let .left(id, owner, exit):
                exits[id] = (owner, exit)
            case let .damaged(id, amount):
                guard let placement = layout.pieces[.card(id)] else { continue }
                scene.effects.flash(at: placement.position, size: placement.scale * 0.8)
                model.float("-\(amount)", at: layout.camera.project(placement.position + [0, 0.3, 0]), color: Theme.rose)
                sounds.play(amount >= 4 ? .hitBig : .hit)
                Haptics.thump(amount >= 4 ? 1 : 0.6)
                if amount >= 5, !scene.reducesMotion { scene.animator.kick() }
            case let .life(id, delta):
                let rect = model.portraitRect(for: id)
                let below = rect.midY < layout.camera.size.height / 2
                model.float(delta > 0 ? "+\(delta)" : "\(delta)", at: CGPoint(x: rect.midX, y: below ? rect.maxY + 16 : rect.minY - 16),
                            color: delta > 0 ? Theme.mint : Theme.rose, size: 34)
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

        for (id, placement) in layout.pieces {
            let cardId = id.cardId
            scene.apply(id, placement: placement, animated: animated, lift: cardId.flatMap { lifts[$0] } ?? 0,
                        direct: held != nil && cardId == held, onArrive: cardId.flatMap { arrivals[$0] })
        }

        for id in scene.views.keys where layout.pieces[id] == nil {
            guard animated, let cardId = id.cardId, let exit = exits[cardId] else {
                leave(id, layout: layout, animated: animated, state: state)
                continue
            }
            switch exit.exit {
            case .died:
                if let view = scene.view(id), let visual = view.visual {
                    scene.effects.crumble(at: view.root.position, color: TableColors.color(visual.colorKey), size: view.root.scale.x)
                }
                sounds.play(.creatureDie)
                retire(id, to: layout.pieces[.graveyard(exit.owner)])
            case .exiled:
                retire(id, to: layout.pieces[.exile(exit.owner)])
                sounds.play(.spellResolve, volume: 0.6)
            case .shuffled:
                retire(id, to: layout.pieces[.library(exit.owner)])
                sounds.play(.shuffle)
            case .bounced, .resolved, .vanished:
                scene.remove(id)
            }
        }
    }

    private func leave(_ id: PieceID, layout: TableLayout, animated: Bool, state: GameState) {
        if animated, let cardId = id.cardId, let view = scene.view(id), let visual = view.visual, visual.kind == .stackCard {
            if let owner = state.players.first(where: { $0.graveyard.contains { $0.id == cardId || $0.name == visual.name } }) {
                sounds.play(.spellResolve, volume: 0.7)
                retire(id, to: layout.pieces[.graveyard(owner.id)])
                return
            }
            sounds.play(.spellResolve, volume: 0.5)
        }
        scene.remove(id)
    }

    private func retire(_ id: PieceID, to pile: Placement?) {
        guard let pile else {
            scene.remove(id)
            return
        }
        var pose = Pose(pile)
        pose.position.y += 0.15
        pose.scale *= 0.6
        scene.retire(id, toward: pose)
    }

    private func land(_ placement: Placement, card: Card?) {
        if placement.zone == .land {
            sounds.play(.landCoin)
            Haptics.light()
            scene.effects.dust(at: placement.position, size: placement.scale * 0.55)
            return
        }
        let power = Int(card?.power ?? "") ?? 0
        sounds.play(power >= 5 ? .creatureLandBig : .creatureLand)
        Haptics.thump(power >= 5 ? 1 : 0.65)
        scene.effects.dust(at: placement.position, size: placement.scale * (power >= 5 ? 1.5 : 1))
        if power >= 5, !scene.reducesMotion { scene.animator.kick() }
    }
}

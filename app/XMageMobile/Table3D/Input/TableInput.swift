import SwiftUI

@Observable
final class TableInput {
    @ObservationIgnored private var touch: Touch?
    @ObservationIgnored private var holdTask: Task<Void, Never>?
    @ObservationIgnored private var followUp: (id: String, expires: ContinuousClock.Instant)?
    @ObservationIgnored var store: GameStore?
    @ObservationIgnored var model: TableModel?

    func began(_ point: CGPoint) {
        guard touch == nil, let model, model.layout != nil else { return }
        var new = Touch(start: point, target: target(at: point))
        if case let .hand(id) = new.target {
            new.wasRaised = model.raisedCardId == id
            model.lowerHand(false)
            if !new.wasRaised {
                model.raisedCardId = id
                SoundBox.shared.play(.cardHover, volume: 0.6)
                Haptics.tick()
                model.relayout()
            }
        }
        touch = new
        holdTask?.cancel()
        holdTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(380))
            guard !Task.isCancelled else { return }
            self?.hold()
        }
    }

    func moved(_ point: CGPoint) {
        guard var current = touch, let model, let state = store?.game else { return }
        let metrics = model.metrics
        if hypot(point.x - current.start.x, point.y - current.start.y) > 10, !current.moved {
            current.moved = true
            holdTask?.cancel()
        }
        guard current.moved else {
            touch = current
            return
        }
        switch current.target {
        case let .hand(id):
            let handTop = model.viewport.height - metrics.handPeek - metrics.handCardHeight * 0.3
            if current.pickedUp {
                model.drag(to: point)
            } else if point.y > handTop, !isPullingUp(point, from: current.start) {
                if let index = HandLayout.index(atX: point.x, count: state.hand.count, metrics: metrics),
                   state.hand.indices.contains(index), state.hand[index].id != id {
                    current.target = .hand(state.hand[index].id)
                    current.wasRaised = false
                    current.start = point
                    model.raisedCardId = state.hand[index].id
                    SoundBox.shared.play(.cardHover, volume: 0.6)
                    Haptics.tick()
                    model.relayout()
                }
            } else if let card = state.hand.first(where: { $0.id == id }), canAct(card) {
                current.pickedUp = true
                model.raisedCardId = nil
                model.draggedCardId = id
                model.dragPoint = point
                SoundBox.shared.play(.cardPick)
                Haptics.light()
                model.relayout()
            }
        case let .piece(pieceId):
            if let id = pieceId.cardId, canDrag(id, state: state) {
                current.arrowing = true
                if let from = model.screenPoint(of: id) {
                    model.dragArrow = (from, point, dropTarget(at: point, from: id, state: state) != nil)
                }
            }
        default:
            break
        }
        touch = current
    }

    private func isPullingUp(_ point: CGPoint, from start: CGPoint) -> Bool {
        let rise = start.y - point.y
        return rise > 16 && rise > abs(point.x - start.x)
    }

    func ended(_ point: CGPoint) {
        holdTask?.cancel()
        guard let current = touch, let model, let store, let state = store.game else {
            cancel()
            return
        }
        touch = nil
        defer {
            model.dragArrow = nil
        }
        if current.held { return }
        switch current.target {
        case let .hand(id):
            guard let card = state.hand.first(where: { $0.id == id }) else { return settle() }
            if current.pickedUp {
                let line = model.viewport.height - model.metrics.handPeek - 46 * model.metrics.unit
                model.draggedCardId = nil
                model.dragPoint = nil
                if point.y < line, canAct(card) {
                    SoundBox.shared.play(.cardPlace)
                    Haptics.rigid()
                    store.activate(card)
                } else {
                    SoundBox.shared.play(.cardPlace, volume: 0.4)
                }
                model.relayout()
            } else if !current.moved, current.wasRaised {
                if canAct(card) {
                    model.raisedCardId = nil
                    SoundBox.shared.play(.cardPlace)
                    Haptics.rigid()
                    store.activate(card)
                    model.relayout()
                } else {
                    settle()
                }
            }
        case let .piece(pieceId):
            if current.arrowing, let id = pieceId.cardId {
                if let drop = dropTarget(at: point, from: id, state: state), let card = state.card(withId: id) {
                    followUp = asksForDefender(state) ? (drop, .now + .seconds(4)) : nil
                    store.activate(card)
                }
            } else if !current.moved {
                model.raisedCardId = nil
                tap(pieceId, state: state)
                model.lowerHand(true)
            }
        case let .bay(playerId):
            guard !current.moved else { return }
            if let player = state.player(withId: playerId), player.choosable {
                store.choosePlayer(player)
            } else {
                model.focus(playerId)
            }
        case .felt:
            guard !current.moved else { return }
            if model.isHandDown || model.inspected != nil {
                dismiss()
            } else {
                model.raisedCardId = nil
                model.lowerHand(true)
            }
            model.spreadLands(nil)
        }
    }

    func cancel() {
        holdTask?.cancel()
        guard let model else { return }
        let dragged = model.draggedCardId != nil
        touch = nil
        model.dragArrow = nil
        model.draggedCardId = nil
        model.dragPoint = nil
        if dragged { model.relayout() }
    }

    func dismiss() {
        guard let model else { return }
        model.inspected = nil
        if model.raisedCardId != nil { settle() }
        if model.focusedPlayerId != nil { model.focus(nil) }
    }

    func promptChanged() {
        guard let store, let follow = followUp, let prompt = store.prompt, let state = store.game else { return }
        followUp = nil
        let offered = prompt.targetIds?.contains(follow.id) == true
            || state.player(withId: follow.id)?.choosable == true
            || state.card(withId: follow.id)?.choosable == true
        guard follow.expires > .now, prompt.kind == .target, offered else { return }
        store.activateId(follow.id)
    }

    func tap(_ pieceId: PieceID, state: GameState) {
        guard let model, let store else { return }
        switch pieceId {
        case let .card(id):
            guard let card = state.card(withId: id) else { return }
            if let placement = model.layout?.pieces[pieceId], placement.zone == .land, placement.stackCount != nil, let owner = placement.ownerId {
                Haptics.light()
                model.spreadLands(LandTile.key(card, ownerId: owner))
                return
            }
            guard canAct(card) else { return }
            SoundBox.shared.play(.cardPick, volume: 0.7)
            Haptics.light()
            store.activate(card)
        case let .graveyard(owner):
            guard let player = state.player(withId: owner) else { return }
            open("\(player.name) · Graveyard", player.graveyard.reversed())
        case let .exile(owner):
            guard let player = state.player(withId: owner) else { return }
            open("\(player.name) · Exile", player.exile + player.companion)
        case let .command(owner):
            guard let player = state.player(withId: owner) else { return }
            let ready = player.command.filter { $0.playable || $0.choosable }
            if ready.count == 1, store.prompt != nil {
                SoundBox.shared.play(.cardPick)
                Haptics.light()
                store.activateId(ready[0].id)
            } else {
                open("\(player.name) · Command Zone", player.command.map(\.asCard))
            }
        case .library:
            model.inspected = nil
        }
    }

    func inspect(_ card: Card) {
        model?.inspected = card
        SoundBox.shared.play(.panelOpen, volume: 0.6)
        Haptics.rigid(0.6)
    }

    private func open(_ title: String, _ cards: [Card]) {
        SoundBox.shared.play(.panelOpen)
        model?.zone = ZoneRequest(title: title, cards: cards)
    }

    private func settle() {
        model?.raisedCardId = nil
        model?.relayout()
    }

    private func hold() {
        guard var current = touch, !current.moved, let state = store?.game else { return }
        let card: Card? = switch current.target {
        case let .hand(id): state.hand.first { $0.id == id }
        case let .piece(pieceId): model?.layout?.pieces[pieceId]?.card
        default: nil
        }
        guard let card, !card.faceDown else { return }
        current.held = true
        touch = current
        inspect(card)
        if case .hand = current.target { settle() }
    }

    private func canAct(_ card: Card) -> Bool {
        card.isActionable && store?.prompt != nil
    }

    private func target(at point: CGPoint) -> TouchTarget {
        guard let model, let layout = model.layout, let state = store?.game else { return .felt }
        let metrics = model.metrics
        if let raised = model.raisedCardId, let placement = layout.pieces[.card(raised)], placement.zone == .hand,
           TableHitTest.contains(point, placement: placement, camera: layout.camera, padding: 0) {
            return .hand(raised)
        }
        if point.y > model.viewport.height - model.viewport.insetBottom - metrics.handPeek - 6 * metrics.unit,
           let index = HandLayout.index(atX: point.x, count: state.hand.count, metrics: metrics), state.hand.indices.contains(index) {
            return .hand(state.hand[index].id)
        }
        if let piece = TableHitTest.piece(at: point, in: layout, where: { _, placement in placement.zone != .hand }) {
            return .piece(piece)
        }
        if state.opponents.count > 1, let ground = layout.camera.ground(at: point), let bay = bay(at: ground, layout: layout, state: state) {
            return bay == model.focusedPlayerId ? .felt : .bay(bay)
        }
        return .felt
    }

    private func bay(at ground: SIMD3<Float>, layout: TableLayout, state: GameState) -> String? {
        state.opponents.first { player in
            guard !layout.hiddenSeats.contains(player.id), let seat = layout.seats[player.id] else { return false }
            return seat.contains(ground)
        }?.id
    }

    private func asksForDefender(_ state: GameState) -> Bool {
        guard model?.mode == .attack else { return true }
        return state.opponents.filter { !$0.hasLeft }.count > 1
            || state.opponents.contains { $0.battlefield.contains { $0.loyalty != nil } }
            || state.players.contains { $0.battlefield.contains { $0.defense != nil } }
    }

    private func canDrag(_ id: String, state: GameState) -> Bool {
        guard let model, let card = state.me?.battlefield.first(where: { $0.id == id }), card.isCreature else { return false }
        return (model.mode == .attack || model.mode == .block) && canAct(card)
    }

    private func dropTarget(at point: CGPoint, from id: String, state: GameState) -> String? {
        guard let model, let layout = model.layout else { return nil }
        if model.mode == .block {
            let piece = TableHitTest.piece(at: point, in: layout) { key, _ in
                key.cardId.map { state.attackerIds.contains($0) } ?? false
            }
            return piece?.cardId
        }
        if let player = state.opponents.first(where: { model.portraitRect(for: $0.id).insetBy(dx: -10, dy: -10).contains(point) }) {
            return player.id
        }
        let walkers = Set(state.opponents.flatMap(\.battlefield).filter { $0.loyalty != nil || $0.defense != nil }.map(\.id))
        if let walker = TableHitTest.piece(at: point, in: layout, where: { key, _ in key.cardId.map(walkers.contains) ?? false }) {
            return walker.cardId
        }
        if let ground = layout.camera.ground(at: point), let bay = bay(at: ground, layout: layout, state: state) {
            return bay
        }
        return nil
    }
}

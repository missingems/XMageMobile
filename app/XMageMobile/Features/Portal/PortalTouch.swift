import SwiftUI

final class PortalTouch {
    let model: PortalModel
    var store: GameStore?

    private var target: PortalTarget?
    private var gesture: (target: PortalTarget, origin: CGPoint)?
    private var start = CGPoint.zero
    private var grip = CGSize.zero
    private var moved = false
    private var held = false
    private var pickedUp = false
    private var repositioning = false
    private var arrowing = false
    private var wasRaised = false
    private var holdTask: Task<Void, Never>?
    private var followUp: (id: String, expires: ContinuousClock.Instant)?

    private var drag: PortalDrag { model.drag }

    init(model: PortalModel) {
        self.model = model
    }

    func changed(_ next: PortalTarget, start origin: CGPoint, location: CGPoint) {
        if gesture?.target != next || gesture?.origin != origin {
            begin(next, at: origin)
        }
        guard target != nil else { return }
        move(to: location)
    }

    private func begin(_ next: PortalTarget, at point: CGPoint) {
        cancel()
        target = next
        gesture = (next, point)
        start = point
        if case let .hand(id) = next {
            wasRaised = model.raised == id
            if !wasRaised { raise(id) }
        }
        holdTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(380))
            guard !Task.isCancelled else { return }
            self?.hold()
        }
    }

    private func raise(_ id: String) {
        withAnimation(.snappy(duration: 0.2)) { model.raised = id }
        SoundBox.shared.play(.cardHover, volume: 0.6)
        Haptics.tick()
    }

    private func move(to point: CGPoint) {
        guard !held, let current = target, let state = store?.game else { return }
        if !moved, hypot(point.x - start.x, point.y - start.y) > 10 {
            moved = true
            holdTask?.cancel()
        }
        guard moved else { return }
        switch current {
        case let .hand(id):
            moveHand(id, to: point, state: state)
        case let .piece(id):
            movePiece(id, to: point, state: state)
        case let .stack(id):
            guard arrowing || (store?.prompt?.kind == .target && model.stack.first?.id == id && model.stack.first?.mine == true) else { return }
            arrowing = true
            drag.arrowFrom = model.spots[id]
            drag.point = point
            drag.arrowValid = aimed(at: point) != nil
        default:
            break
        }
    }

    private func moveHand(_ id: String, to point: CGPoint, state: GameState) {
        let frame = model.frame
        if pickedUp {
            drag.point = point
            guard let item = model.hand.first(where: { $0.id == id }), item.isPermanent, point.y < frame.h * 0.8 else {
                model.preview(nil, moving: nil)
                return
            }
            let grid = model.grid(mine: true, adding: 1)
            let seat = frame.unsee(point)
            model.preview(grid.slot(x: (seat.x - frame.w / 2) / frame.k, up: (frame.h / 2 - seat.y) / frame.k), moving: nil)
            return
        }
        let rise = start.y - point.y
        let pulling = rise > 16 && rise > abs(point.x - start.x)
        if pulling || point.y < frame.h - 160 * frame.k {
            guard let card = state.hand.first(where: { $0.id == id }), canAct(card) else { return }
            pickedUp = true
            drag.point = point
            drag.held = .hand(id)
            withAnimation(.snappy(duration: 0.2)) { model.raised = nil }
            SoundBox.shared.play(.cardPick)
            Haptics.light()
            return
        }
        let count = model.hand.count
        guard count > 0 else { return }
        let gap = PortalHandMetrics.gap(count: count, frame: frame)
        let index = min(max(Int(((point.x - frame.w / 2) / gap + CGFloat(count - 1) / 2).rounded()), 0), count - 1)
        let other = model.hand[index].id
        guard other != id else { return }
        target = .hand(other)
        wasRaised = false
        start = point
        moved = false
        raise(other)
    }

    private func movePiece(_ id: String, to point: CGPoint, state: GameState) {
        let frame = model.frame
        guard let item = model.mine.first(where: { $0.id == id }) else { return }
        if !repositioning, !arrowing {
            if let card = state.card(withId: id), card.isCreature, model.mode == .attack || model.mode == .block, canAct(card) {
                arrowing = true
                drag.arrowFrom = model.spots[id]
            } else {
                repositioning = true
                let from = frame.unsee(start)
                grip = CGSize(width: item.centre.x - from.x, height: item.centre.y - from.y)
                drag.held = .piece(id)
            }
        }
        if arrowing {
            drag.point = point
            drag.arrowValid = dropTarget(at: point, state: state) != nil
            return
        }
        let seat = frame.unsee(point)
        let spot = CGPoint(x: seat.x + grip.width, y: seat.y + grip.height)
        drag.point = spot
        let grid = model.grid(mine: true)
        model.preview(nil, moving: (id, grid.slot(x: (spot.x - frame.w / 2) / frame.k, up: (frame.h / 2 - spot.y) / frame.k)))
    }

    func ended(at point: CGPoint) {
        holdTask?.cancel()
        gesture = nil
        guard let current = target, let store, let state = store.game else {
            cancel()
            return
        }
        defer { reset() }
        if held { return }
        switch current {
        case let .hand(id):
            endHand(id, at: point, state: state)
        case let .piece(id):
            if arrowing {
                drag.arrowFrom = nil
                if let drop = dropTarget(at: point, state: state), let card = state.card(withId: id) {
                    followUp = asksForDefender(state) ? (drop, .now + .seconds(4)) : nil
                    store.activate(card)
                }
            } else if repositioning {
                let frame = model.frame
                let grid = model.grid(mine: true)
                let slot = grid.slot(x: (drag.point.x - frame.w / 2) / frame.k, up: (frame.h / 2 - drag.point.y) / frame.k)
                model.preview(nil, moving: (id, slot))
                model.place(id, at: slot)
                SoundBox.shared.play(.cardPlace, volume: 0.6)
            } else if !moved {
                tap(current)
            }
        case .stack where arrowing:
            drag.arrowFrom = nil
            if let id = aimed(at: point) {
                SoundBox.shared.play(.cardPick, volume: 0.7)
                Haptics.light()
                store.activateId(id)
            }
        default:
            if !moved { tap(current) }
        }
    }

    private func aimed(at point: CGPoint) -> String? {
        let reach = 74 * model.frame.k
        return (store?.prompt?.targetIds ?? []).compactMap { id in
            model.spots[id].map { (id, hypot($0.x - point.x, $0.y - point.y)) }
        }
        .filter { $0.1 < reach }
        .min { $0.1 < $1.1 }?.0
    }

    private func endHand(_ id: String, at point: CGPoint, state: GameState) {
        guard let card = state.hand.first(where: { $0.id == id }) else { return }
        if pickedUp {
            let frame = model.frame
            if point.y < frame.h * 0.8, canAct(card) {
                if let item = model.hand.first(where: { $0.id == id }), item.isPermanent {
                    let grid = model.grid(mine: true, adding: 1)
                    let seat = frame.unsee(point)
                    model.drop(id, at: grid.slot(x: (seat.x - frame.w / 2) / frame.k, up: (frame.h / 2 - seat.y) / frame.k))
                }
                SoundBox.shared.play(.cardPlace)
                Haptics.rigid()
                store?.activate(card)
            } else {
                SoundBox.shared.play(.cardPlace, volume: 0.4)
            }
        } else if !moved, wasRaised {
            if canAct(card) {
                SoundBox.shared.play(.cardPlace)
                Haptics.rigid()
                store?.activate(card)
            }
            withAnimation(.snappy(duration: 0.2)) { model.raised = nil }
        }
    }

    func tap(_ tapped: PortalTarget) {
        guard let store, let state = store.game else { return }
        withAnimation(.snappy(duration: 0.2)) { model.raised = nil }
        switch tapped {
        case let .hand(id):
            guard let card = state.hand.first(where: { $0.id == id }) else { return }
            if canAct(card) { store.activate(card) } else { inspect(card) }
        case let .piece(id):
            guard let card = state.card(withId: id), canAct(card) else { return }
            activate(card)
        case let .land(key):
            guard let group = (model.myLands + model.theirLands).first(where: { $0.id == key }) else { return }
            let cards = group.cardIds.compactMap { state.card(withId: $0) }.filter(canAct)
            if store.prompt?.kind == .target, differ(cards, in: state) {
                open(group.name, cards)
            } else if let card = cards.first {
                activate(card)
            }
        case let .stack(id):
            guard let card = state.card(withId: id) else { return }
            if canAct(card) { activate(card) } else if !card.faceDown { inspect(card) }
        case let .pile(kind, playerId):
            openPile(kind, playerId: playerId, state: state)
        case let .seat(id):
            guard let player = state.player(withId: id) else { return }
            if player.choosable, store.prompt != nil {
                store.choosePlayer(player)
            } else if store.prompt?.kind == .target, store.prompt?.targetIds?.contains(id) == true {
                store.activateId(id)
            } else {
                model.tell(id)
            }
        }
    }

    private func differ(_ cards: [Card], in state: GameState) -> Bool {
        let hosts = Set(state.players.flatMap(\.battlefield).compactMap(\.attachedTo))
        let kinds = cards.map { card in
            "\(card.isTapped)|\(card.counters.map { "\($0.name)\($0.count)" }.joined())|\(hosts.contains(card.id) ? card.id : "")"
        }
        return Set(kinds).count > 1
    }

    private func activate(_ card: Card) {
        SoundBox.shared.play(.cardPick, volume: 0.7)
        Haptics.light()
        store?.activate(card)
    }

    private func openPile(_ kind: PortalPileItem.Kind, playerId: String, state: GameState) {
        guard let store, let player = state.player(withId: playerId) else { return }
        switch kind {
        case .library:
            break
        case .graveyard:
            open("\(player.name) · Graveyard", player.graveyard.reversed())
        case .exile:
            open("\(player.name) · Exile", player.exile + player.companion)
        case .command:
            let ready = player.command.filter { $0.playable || $0.choosable }
            if ready.count == 1, store.prompt != nil {
                SoundBox.shared.play(.cardPick)
                Haptics.light()
                store.activateId(ready[0].id)
            } else {
                open("\(player.name) · Command Zone", player.command.map(\.asCard))
            }
        }
    }

    private func open(_ title: String, _ cards: [Card]) {
        SoundBox.shared.play(.panelOpen)
        model.zone = ZoneRequest(title: title, cards: cards)
    }

    func openRevealedHand(of playerId: String) {
        guard let state = store?.game, let player = state.player(withId: playerId),
              let group = state.revealed?.last(where: { $0.kind == .hand && $0.title.localizedStandardContains(player.name) }) else { return }
        open(group.heading, group.cards)
    }

    func inspect(_ card: Card) {
        guard !card.faceDown else { return }
        model.inspected = card
        SoundBox.shared.play(.panelOpen, volume: 0.6)
        Haptics.rigid(0.6)
    }

    func show(_ tapped: PortalTarget) {
        if let card = card(for: tapped) { inspect(card) }
    }

    private func card(for tapped: PortalTarget) -> Card? {
        guard let state = store?.game else { return nil }
        switch tapped {
        case let .hand(id), let .piece(id), let .stack(id):
            return state.card(withId: id)
        case let .land(key):
            return (model.myLands + model.theirLands).first { $0.id == key }?.cardIds.first.flatMap { state.card(withId: $0) }
        case let .pile(kind, playerId):
            let player = state.player(withId: playerId)
            return switch kind {
            case .library: nil
            case .graveyard: player?.graveyard.last
            case .exile: player?.exile.last ?? player?.companion.last
            case .command: player?.command.first?.asCard
            }
        case .seat:
            return nil
        }
    }

    private func hold() {
        guard target != nil, !moved, let current = target, let card = card(for: current), !card.faceDown else { return }
        held = true
        inspect(card)
        if case .hand = current {
            withAnimation(.snappy(duration: 0.2)) { model.raised = nil }
        }
    }

    func felt() {
        withAnimation(.snappy(duration: 0.2)) {
            model.raised = nil
            model.isFanned = false
        }
    }

    func tapOrb() {
        switch model.orb.tap {
        case .none:
            break
        case .openFan:
            SoundBox.shared.play(.panelOpen, volume: 0.5)
            Haptics.light()
            withAnimation(.spring(duration: 0.4, bounce: 0.2)) { model.isFanned = true }
        case .closeFan:
            felt()
        }
    }

    func run(_ command: DockAction.Command) {
        guard let store else { return }
        withAnimation(.snappy(duration: 0.25)) { model.isFanned = false }
        SoundBox.shared.play(.buttonPrimary)
        Haptics.light()
        switch command {
        case .done: store.done()
        case let .answer(value): store.answer(value)
        case .special: store.special()
        case .reopen: store.reopenPrompt()
        case .cancelSkip: store.cancelSkip()
        case let .perform(action): store.perform(action)
        case .none: break
        }
    }

    func skip(to entry: PortalFanEntry) {
        withAnimation(.snappy(duration: 0.25)) { model.isFanned = false }
        SoundBox.shared.play(.buttonPrimary)
        Haptics.light()
        store?.skip(to: entry.phase, mine: entry.mine, passesTurn: entry.passesTurn)
    }

    func released(_ released: PortalTarget) {
        guard gesture?.target == released else { return }
        gesture = nil
        cancel()
    }

    func cancel() {
        holdTask?.cancel()
        reset()
    }

    private func reset() {
        holdTask?.cancel()
        let wasDragging = pickedUp || repositioning
        target = nil
        moved = false
        held = false
        pickedUp = false
        repositioning = false
        arrowing = false
        drag.arrowFrom = nil
        if wasDragging {
            drag.held = nil
            model.preview(nil, moving: nil)
        }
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

    private func canAct(_ card: Card) -> Bool {
        card.isActionable && store?.prompt != nil
    }

    private func asksForDefender(_ state: GameState) -> Bool {
        guard model.mode == .attack else { return true }
        return state.opponents.filter { !$0.hasLeft }.count > 1
            || state.opponents.contains { $0.battlefield.contains { $0.loyalty != nil } }
            || state.players.contains { $0.battlefield.contains { $0.defense != nil } }
    }

    private func dropTarget(at point: CGPoint, state: GameState) -> String? {
        let frame = model.frame
        func near(_ id: String, _ reach: CGFloat) -> Bool {
            guard let spot = model.spots[id] else { return false }
            return abs(point.x - spot.x) < reach && abs(point.y - spot.y) < reach * 1.3
        }
        let cardReach = model.grid(mine: false).card * frame.k * 0.5
        if model.mode == .block {
            return model.theirs.map(\.id).first { state.attackerIds.contains($0) && near($0, cardReach) }
        }
        if let player = state.opponents.first(where: { near($0.id, 70 * frame.k) }) { return player.id }
        let walkers = Set(state.opponents.flatMap(\.battlefield).filter { $0.loyalty != nil || $0.defense != nil }.map(\.id))
        if let walker = model.theirs.map(\.id).first(where: { walkers.contains($0) && near($0, cardReach) }) { return walker }
        if let opponent = state.opponents.first, point.y < frame.h * 0.42, point.x > frame.w * 0.25, point.x < frame.w * 0.75 {
            return opponent.id
        }
        return nil
    }
}

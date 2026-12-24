import CoreGraphics
import simd

nonisolated struct TableLayout: Equatable, Sendable {
    static let tokenWidth: Float = 1.04
    static let tokenDepth: Float = 0.87
    static let coinSize: Float = 0.74
    static let cardHeight: Float = 0.045
    static let farEdge: Float = -3.05
    static let nearEdge: Float = 2.66
    static let halfWidth: Float = 4.55

    var camera: TableCamera
    var seats: [String: SeatFrame]
    var pieces: [PieceID: Placement]

    static func camera(viewport: TableViewport, seats: [String: SeatFrame], focus: String?) -> TableCamera {
        let metrics = ScreenMetrics(viewport: viewport)
        let farY = metrics.topBand
        let nearY = viewport.height - metrics.handPeek - viewport.insetBottom
        var camera = TableCamera.fit(far: farEdge, near: nearEdge, halfWidth: halfWidth, farY: farY, nearY: nearY, size: viewport.size)
        if let fold = viewport.horizontalFold {
            camera.aim(z: 0, atY: fold.midY)
        }
        if let focus, let seat = seats[focus] {
            let depth = 1.55 * seat.scale
            camera = TableCamera.fit(far: seat.origin.z - depth, near: seat.origin.z + depth + 1.3, halfWidth: 3.9 * seat.scale,
                                     farY: farY, nearY: nearY, centreX: seat.origin.x, size: viewport.size)
        }
        return camera
    }

    static func make(_ input: LayoutInput) -> TableLayout {
        let state = input.state
        var seats: [String: SeatFrame] = [:]
        if let me = state.me ?? state.players.first {
            seats[me.id] = .mine()
            let others = state.players.filter { $0.id != me.id }
            for (player, frame) in zip(others, SeatFrame.opponents(others.count)) {
                seats[player.id] = frame
            }
        }
        let focus = input.focusedPlayerId.flatMap { seats[$0] != nil ? $0 : nil }
        let camera = camera(viewport: input.viewport, seats: seats, focus: focus)
        var layout = TableLayout(camera: camera, seats: seats, pieces: [:])
        for player in state.players {
            guard let seat = seats[player.id] else { continue }
            layout.addBattlefield(of: player, seat: seat, input: input)
            layout.addPiles(of: player, seat: seat, input: input)
        }
        layout.addCombat(input)
        layout.addAttachments(input)
        layout.addStack(input)
        layout.addHand(input)
        return layout
    }

    func glow(for card: Card, input: LayoutInput) -> PieceGlow? {
        if card.selected { return .selected }
        if input.targetIds.contains(card.id) { return .target }
        if card.choosable { return input.promptMode == .attack || input.promptMode == .block ? .playable : .target }
        if card.playable { return .playable }
        return input.state.attackerIds.contains(card.id) ? .attack : nil
    }

    private func permanent(_ card: Card, kind: PieceKind, zone: SeatZone, owner: Player, seat: SeatFrame, x: Float, forward: Float,
                           height: Float, scale: Float, input: LayoutInput) -> Placement {
        var placement = Placement(position: seat.point(x, forward, height), orientation: seat.rotation, scale: scale * seat.scale,
                                  kind: kind, zone: zone, ownerId: owner.id, card: card)
        placement.glow = glow(for: card, input: input)
        placement.faceDown = card.faceDown
        placement.asleep = card.summoningSick == true && card.isCreature && owner.isActive
        if card.isTapped {
            placement.orientation = simd_quatf(angle: -22 * .pi / 180, axis: [0, 1, 0]) * placement.orientation
            placement.dimmed = !card.isActionable && !input.state.attackerIds.contains(card.id)
        }
        return placement
    }

    private mutating func addBattlefield(of player: Player, seat: SeatFrame, input: LayoutInput) {
        let creatures = player.creatures
        let row = RowLayout.fit(count: creatures.count, itemWidth: Self.tokenWidth, width: seat.rowWidth)
        for (index, card) in creatures.enumerated() {
            pieces[.card(card.id)] = permanent(card, kind: .token, zone: .creature, owner: player, seat: seat,
                                               x: row.offsets[index], forward: 0.58, height: Float(index) * 0.006, scale: row.scale, input: input)
        }

        let others = player.otherPermanents
        let stacks = LandStacks.group(player.lands)
        let total = seat.rowWidth
        let otherNeed = Float(others.count) * (Self.tokenWidth * 0.86)
        let landNeed = Float(stacks.count) * (Self.coinSize + 0.08)
        var otherWidth = others.isEmpty ? 0 : min(otherNeed, total - min(landNeed, total * 0.55))
        otherWidth = max(otherWidth, others.isEmpty ? 0 : total * 0.3)
        let gap: Float = others.isEmpty || stacks.isEmpty ? 0 : 0.2
        let landWidth = stacks.isEmpty ? 0 : min(landNeed, total - otherWidth - gap)
        let used = otherWidth + gap + landWidth

        let otherRow = RowLayout.fit(count: others.count, itemWidth: Self.tokenWidth * 0.82, width: max(otherWidth, Self.tokenWidth), spacing: 0.06, minimumVisible: 0.45)
        for (index, card) in others.enumerated() {
            pieces[.card(card.id)] = permanent(card, kind: .token, zone: .permanent, owner: player, seat: seat,
                                               x: -used / 2 + otherWidth / 2 + otherRow.offsets[index], forward: -0.62,
                                               height: Float(index) * 0.006, scale: 0.82 * otherRow.scale, input: input)
        }

        let landRow = RowLayout.fit(count: stacks.count, itemWidth: Self.coinSize, width: max(landWidth, Self.coinSize), spacing: 0.08, minimumVisible: 0.6)
        for (index, stack) in stacks.enumerated() {
            let top = stack.firstIndex(where: \.isActionable) ?? stack.count - 1
            var ordered = stack
            ordered.append(ordered.remove(at: top))
            let x = used / 2 - landWidth / 2 + landRow.offsets[index]
            for (level, card) in ordered.enumerated() {
                let visible = max(0, level - max(0, ordered.count - 4))
                var placement = permanent(card, kind: .coin, zone: .land, owner: player, seat: seat,
                                          x: x + Float(visible) * 0.035, forward: -0.66 + Float(visible) * 0.035,
                                          height: Float(visible) * 0.075 + Float(index) * 0.004, scale: landRow.scale, input: input)
                if level < ordered.count - 1 {
                    placement.glow = nil
                    placement.hidden = level < ordered.count - 4
                } else if ordered.count > 1 {
                    placement.stackCount = ordered.count
                }
                pieces[.card(card.id)] = placement
            }
        }
    }

    private mutating func addPiles(of player: Player, seat: SeatFrame, input: LayoutInput) {
        let sideScale: Float = 0.82
        var library = Placement(position: seat.point(seat.sideX, -0.72), orientation: seat.rotation, scale: sideScale * seat.scale,
                                kind: .pileCard, zone: .library, ownerId: player.id)
        library.faceDown = true
        library.pileCount = player.libraryCount
        pieces[.library(player.id)] = library

        var grave = Placement(position: seat.point(seat.sideX, 0.16), orientation: seat.rotation, scale: sideScale * 0.92 * seat.scale,
                              kind: .pileCard, zone: .graveyard, ownerId: player.id, card: player.graveyard.last)
        grave.pileCount = player.graveyard.count
        grave.hidden = player.graveyard.isEmpty
        grave.glow = player.graveyard.contains(where: \.isActionable) ? .playable : nil
        pieces[.graveyard(player.id)] = grave

        var exile = Placement(position: seat.point(seat.sideX, 0.95), orientation: seat.rotation, scale: 0.8 * seat.scale,
                              kind: .rift, zone: .exile, ownerId: player.id, card: player.exile.last)
        exile.pileCount = player.exile.count
        exile.hidden = player.exile.isEmpty
        exile.glow = player.exile.contains(where: \.isActionable) || player.companion.contains(where: \.isActionable) ? .playable : nil
        pieces[.exile(player.id)] = exile

        if input.state.isCommander || !player.command.isEmpty {
            let object = player.command.first(where: { $0.playable || $0.choosable }) ?? player.command.first
            var pedestal = Placement(position: seat.point(-seat.sideX, 0.5), orientation: seat.rotation, scale: seat.scale,
                                     kind: .pedestal, zone: .command, ownerId: player.id, card: object?.asCard)
            pedestal.pileCount = player.command.count
            pedestal.glow = object.map { $0.playable ? .playable : $0.choosable ? .target : nil } ?? nil
            pieces[.command(player.id)] = pedestal
        }
    }

    private mutating func addCombat(_ input: LayoutInput) {
        let state = input.state
        for group in state.combat {
            for id in group.attackerIds {
                guard var attacker = pieces[.card(id)], let owner = attacker.ownerId, let seat = seats[owner] else { continue }
                let goal = group.defenderId.flatMap { defender in
                    seats[defender]?.origin ?? pieces[.card(defender)]?.position
                } ?? SIMD3(attacker.position.x, 0, attacker.position.z + seat.facing)
                var direction = goal - attacker.position
                direction.y = 0
                let length = simd_length(direction)
                if length > 0.01 {
                    attacker.position += direction / length * 0.35 * seat.scale
                }
                attacker.position.y += 0.1
                attacker.orientation = simd_quatf(angle: seat.facing * 0.13, axis: seat.rotation.act([1, 0, 0])) * attacker.orientation
                if attacker.glow == nil { attacker.glow = .attack }
                attacker.asleep = false
                pieces[.card(id)] = attacker
            }
            let count = group.blockerIds.count
            for (index, id) in group.blockerIds.enumerated() {
                guard var blocker = pieces[.card(id)], let first = group.attackerIds.first, let attacker = pieces[.card(first)],
                      let owner = blocker.ownerId, let seat = seats[owner] else { continue }
                let spread = (Float(index) - Float(count - 1) / 2) * Self.tokenWidth * 0.62 * blocker.scale
                blocker.position = SIMD3(attacker.position.x + spread, blocker.position.y + 0.02 + Float(index) * 0.006,
                                         attacker.position.z - seat.facing * Self.tokenDepth * 0.92 * max(attacker.scale, blocker.scale))
                pieces[.card(id)] = blocker
            }
        }
    }

    private mutating func addAttachments(_ input: LayoutInput) {
        var depth: [String: Int] = [:]
        for player in input.state.players {
            guard let ownerSeat = seats[player.id] else { continue }
            for card in player.battlefield {
                guard let hostId = card.attachedTo else { continue }
                let index = depth[hostId, default: 0]
                depth[hostId] = index + 1
                var placement: Placement
                if let host = pieces[.card(hostId)] {
                    placement = permanent(card, kind: .token, zone: .attached, owner: player, seat: ownerSeat, x: 0, forward: 0, height: 0, scale: 1, input: input)
                    placement.scale = host.scale * 0.8
                    let step = Float(index + 1)
                    placement.position = host.position + SIMD3(0.2 * step * host.scale, -0.004 * step, -0.24 * step * host.scale)
                    placement.orientation = host.orientation
                } else {
                    placement = permanent(card, kind: .token, zone: .attached, owner: player, seat: ownerSeat,
                                          x: -2.6 + Float(index), forward: -0.1, height: 0, scale: 0.6, input: input)
                }
                placement.asleep = false
                pieces[.card(card.id)] = placement
            }
        }
    }

    private mutating func addStack(_ input: LayoutInput) {
        let stack = input.state.stack
        let metrics = ScreenMetrics(viewport: input.viewport)
        let tilt = simd_quatf(angle: (.pi / 2 - TableCamera.pitch) * 0.8, axis: [1, 0, 0])
        let width = 78 * metrics.unit
        let right = input.viewport.width - metrics.trailing - 12
        let middle = input.viewport.height * 0.44
        for (index, card) in stack.prefix(6).enumerated() {
            let depth = camera.distance * 0.72 + Float(index) * 0.09
            let point = CGPoint(x: right - width * 0.55 - CGFloat(index) * width * 0.2,
                                y: middle - CGFloat(index) * width * 0.17)
            var placement = Placement(position: camera.world(at: point, depth: depth), orientation: tilt,
                                      scale: camera.worldLength(width, depth: depth) / 0.63, kind: .stackCard, zone: .stack,
                                      ownerId: card.controllerId, card: card)
            placement.glow = glow(for: card, input: input)
            pieces[.card(card.id)] = placement
        }
    }

    private mutating func addHand(_ input: LayoutInput) {
        let hand = input.state.hand
        guard !hand.isEmpty else { return }
        let metrics = ScreenMetrics(viewport: input.viewport)
        let slots = HandLayout.slots(count: hand.count, metrics: metrics, raised: hand.firstIndex { $0.id == input.raisedCardId })
        let base = camera.distance * 0.4
        for (index, card) in hand.enumerated() {
            let slot = slots[index]
            var width = slot.width
            var center = slot.center
            var angle = slot.angle
            var depth = base - Float(index) * 0.006
            if card.playable || card.choosable { center.y -= 12 * metrics.unit }
            if card.id == input.raisedCardId {
                center.y = input.viewport.height - metrics.handCardHeight * HandLayout.raisedScale / 2 - metrics.bottom
                depth = base * 0.9
                angle = 0
            }
            if card.id == input.draggedCardId, let drag = input.dragPoint {
                center = CGPoint(x: CGFloat(drag.x), y: CGFloat(drag.y))
                width = metrics.handCardWidth * 1.05
                depth = base * 0.88
                angle = 0
            }
            var placement = Placement(position: camera.world(at: center, depth: depth),
                                      orientation: camera.facing * simd_quatf(angle: -angle, axis: [0, 1, 0]),
                                      scale: camera.worldLength(width, depth: depth) / 0.63, kind: .handCard, zone: .hand,
                                      ownerId: input.state.me?.id, card: card)
            placement.glow = glow(for: card, input: input)
            pieces[.card(card.id)] = placement
        }
    }
}

import CoreGraphics
import simd

nonisolated struct TableLayout: Equatable, Sendable {
    static let tokenWidth: Float = 1.04
    static let tokenDepth: Float = 0.87
    static let cardHeight: Float = 0.045
    static let farEdge: Float = -3.05
    static let nearEdge: Float = 3.0
    static let crowdedNearEdge: Float = 3.08
    static let halfWidth: Float = 4.55

    var camera: TableCamera
    var seats: [String: SeatFrame]
    var pieces: [PieceID: Placement]
    var hiddenSeats: Set<String> = []

    static let hubCentre: SIMD3<Float> = [0, 0, -0.82]

    static func camera(viewport: TableViewport, isCrowded: Bool) -> TableCamera {
        let metrics = ScreenMetrics(viewport: viewport)
        let nearY = viewport.height - metrics.tableBottom - viewport.insetBottom
        var camera = TableCamera.fit(far: farEdge, near: isCrowded ? crowdedNearEdge : nearEdge, halfWidth: halfWidth, farY: isCrowded ? metrics.crowdedTopBand : metrics.topBand, nearY: nearY, size: viewport.size)
        if let fold = viewport.horizontalFold {
            camera.aim(z: isCrowded ? 0.35 : 0, atY: fold.midY)
        }
        return camera
    }

    static func order(_ players: [Player]) -> [Player] {
        guard let mine = players.firstIndex(where: \.isYou) else { return players }
        return Array(players[mine...] + players[..<mine])
    }

    static func make(_ input: LayoutInput) -> TableLayout {
        let state = input.state
        let ordered = order(state.players)
        let focus = input.focusedPlayerId.flatMap { id in ordered.dropFirst().contains { $0.id == id } ? id : nil }
        var seats: [String: SeatFrame] = [:]
        for (player, frame) in zip(ordered, SeatFrame.arrange(ordered.count)) {
            seats[player.id] = frame
        }
        if let focus, let first = ordered.first {
            seats[first.id] = .duelMine
            seats[focus] = .duelTheirs
        }
        let camera = camera(viewport: input.viewport, isCrowded: ordered.count > 2 && focus == nil)
        var layout = TableLayout(camera: camera, seats: seats, pieces: [:])
        for player in ordered {
            guard let seat = seats[player.id] else { continue }
            layout.addBattlefield(of: player, seat: seat, input: input)
            layout.addPiles(of: player, seat: seat, input: input)
        }
        if let focus {
            layout.hiddenSeats = Set(ordered.dropFirst().map(\.id)).subtracting([focus])
            for (id, placement) in layout.pieces where placement.ownerId.map(layout.hiddenSeats.contains) == true {
                layout.pieces[id]?.hidden = true
            }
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
        placement.turn = seat.yaw
        placement.asleep = card.summoningSick == true && card.isCreature && owner.isActive
        if card.isTapped {
            if kind != .tile { placement.orientation = simd_quatf(angle: -22 * .pi / 180, axis: [0, 1, 0]) * placement.orientation }
            placement.dimmed = !card.isActionable && !input.state.attackerIds.contains(card.id)
        }
        return placement
    }

    private mutating func addBattlefield(of player: Player, seat: SeatFrame, input: LayoutInput) {
        let creatures = player.creatures + (seat.style == .slim ? player.otherPermanents : [])
        let row = RowLayout.fit(count: creatures.count, itemWidth: Self.tokenWidth, width: seat.rowWidth, minimumVisible: seat.style == .slim ? 0.42 : 0.55)
        for (index, card) in creatures.enumerated() {
            pieces[.card(card.id)] = permanent(card, kind: .token, zone: card.isCreature ? .creature : .permanent, owner: player, seat: seat,
                                               x: row.offsets[index], forward: seat.creatureRow, height: Float(index) * 0.006, scale: row.scale, input: input)
        }

        let others = seat.style == .slim ? [] : player.otherPermanents
        let otherRow = RowLayout.fit(count: others.count, itemWidth: Self.tokenWidth * 0.82, width: seat.rowWidth, minimumVisible: 0.45)
        for (index, card) in others.enumerated() {
            pieces[.card(card.id)] = permanent(card, kind: .token, zone: .permanent, owner: player, seat: seat,
                                               x: otherRow.offsets[index], forward: seat.otherRow,
                                               height: Float(index) * 0.006, scale: 0.82 * otherRow.scale, input: input)
        }

        addLands(of: player, seat: seat, input: input)
    }

    private mutating func addLands(of player: Player, seat: SeatFrame, input: LayoutInput) {
        let hosts = Set(input.state.players.flatMap(\.battlefield).compactMap(\.attachedTo))
        let piles = LandTile.piles(player.lands, openName: input.openLands.flatMap { open in
            player.lands.first { LandTile.key($0, ownerId: player.id) == open }?.name
        }) { card in
            card.choosable || card.selected || input.targetIds.contains(card.id) || (input.isPaying && card.playable)
                || hosts.contains(card.id) || card.counters.contains { $0.count > 0 }
        }
        let fit = LandTile.fit(piles, width: seat.rowWidth)
        for (pile, start) in zip(piles, fit.starts) {
            for (index, card) in pile.enumerated() {
                let depth = pile.count - 1 - index
                let step = Float(max(0, LandTile.shownInPile - 1 - depth) - max(0, LandTile.shownInPile - pile.count))
                var placement = permanent(card, kind: .tile, zone: .land, owner: player, seat: seat, x: start, forward: seat.landRow,
                                          height: 0, scale: fit.scale, input: input)
                if !card.isTapped {
                    placement.position.y += sin(abs(seat.landLean)) * LandTile.depth / 2 * placement.scale
                    placement.orientation = placement.orientation * simd_quatf(angle: seat.landLean, axis: [1, 0, 0])
                }
                placement.position += placement.orientation.act([LandTile.pileStep, LandTile.thickness + 0.004, 0] * step * placement.scale)
                placement.hidden = depth >= LandTile.shownInPile
                if pile.count > 1, depth == 0 { placement.stackCount = pile.count }
                pieces[.card(card.id)] = placement
            }
        }
    }

    private mutating func addPiles(of player: Player, seat: SeatFrame, input: LayoutInput) {
        let librarySpot = seat.pile(.library)
        let graveSpot = seat.pile(.graveyard)
        let exileSpot = seat.pile(.exile)
        var library = Placement(position: seat.point(librarySpot.x, librarySpot.forward), orientation: seat.rotation, scale: librarySpot.scale * seat.scale,
                                kind: .pileCard, zone: .library, ownerId: player.id)
        library.faceDown = true
        library.pileCount = player.libraryCount
        library.turn = seat.yaw
        pieces[.library(player.id)] = library

        var grave = Placement(position: seat.point(graveSpot.x, graveSpot.forward), orientation: seat.rotation, scale: graveSpot.scale * seat.scale,
                              kind: .pileCard, zone: .graveyard, ownerId: player.id, card: player.graveyard.last)
        grave.pileCount = player.graveyard.count
        grave.hidden = player.graveyard.isEmpty
        grave.glow = player.graveyard.contains(where: \.isActionable) ? .playable : nil
        grave.turn = seat.yaw
        pieces[.graveyard(player.id)] = grave

        var exile = Placement(position: seat.point(exileSpot.x, exileSpot.forward), orientation: seat.rotation, scale: exileSpot.scale * seat.scale,
                              kind: .rift, zone: .exile, ownerId: player.id, card: player.exile.last)
        exile.pileCount = player.exile.count
        exile.hidden = player.exile.isEmpty
        exile.glow = player.exile.contains(where: \.isActionable) || player.companion.contains(where: \.isActionable) ? .playable : nil
        exile.turn = seat.yaw
        pieces[.exile(player.id)] = exile

        if input.state.isCommander || !player.command.isEmpty {
            let object = player.command.first(where: { $0.playable || $0.choosable }) ?? player.command.first
            let spot = seat.pile(.command)
            var pedestal = Placement(position: seat.point(spot.x, spot.forward), orientation: seat.rotation, scale: spot.scale * seat.scale,
                                     kind: .pedestal, zone: .command, ownerId: player.id, card: object?.asCard)
            pedestal.pileCount = player.command.count
            pedestal.glow = object.map { $0.playable ? .playable : $0.choosable ? .target : nil } ?? nil
            pedestal.turn = seat.yaw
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
                } ?? (attacker.position + seat.ahead)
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
                      let owner = attacker.ownerId, let seat = seats[owner] else { continue }
                blocker.scale = min(blocker.scale, attacker.scale)
                let size = max(attacker.scale, blocker.scale)
                let spread = (Float(index) - Float(count - 1) / 2) * Self.tokenWidth * 0.62 * blocker.scale
                let sideways = abs(blocker.turn - attacker.turn) > 0.1
                let gap = (sideways ? (Self.tokenWidth + Self.tokenDepth) / 2 : Self.tokenDepth) * 0.92 * size
                let spot = attacker.position + seat.ahead * gap + seat.rotation.act([spread, 0, 0])
                blocker.position = [spot.x, blocker.position.y + 0.02 + Float(index) * 0.006, spot.z]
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
                    placement.position = host.position + ownerSeat.rotation.act([0.2 * step * host.scale, -0.004 * step, -0.24 * step * host.scale])
                    placement.orientation = host.orientation
                    placement.hidden = host.hidden
                } else {
                    placement = permanent(card, kind: .token, zone: .attached, owner: player, seat: ownerSeat,
                                          x: -2.6 + Float(index), forward: -0.1, height: 0, scale: 0.6, input: input)
                    placement.hidden = hiddenSeats.contains(player.id)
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
        let metrics = ScreenMetrics(viewport: input.viewport, isHandTucked: input.isHandTucked)
        let slots = HandLayout.slots(count: hand.count, metrics: metrics, raised: hand.firstIndex { $0.id == input.raisedCardId })
        let base = camera.distance * 0.4
        for (index, card) in hand.enumerated() {
            let slot = slots[index]
            var width = slot.width
            var center = slot.center
            var angle = slot.angle
            var depth = base - Float(index) * 0.006
            if card.playable || card.choosable { center.y -= (metrics.isHandTucked ? 6 : 12) * metrics.unit }
            if card.id == input.raisedCardId {
                center.y = input.viewport.height - metrics.raisedCardWidth / 0.716 / 2 - metrics.bottom
                depth = base * 0.9
                angle = 0
            }
            if card.id == input.draggedCardId, let drag = input.dragPoint {
                center = CGPoint(x: CGFloat(drag.x), y: CGFloat(drag.y))
                width = metrics.draggedCardWidth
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

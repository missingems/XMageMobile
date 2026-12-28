import RealityKit
import SwiftUI

@Observable
final class TableModel {
    private(set) var layout: TableLayout?
    private(set) var viewport = TableViewport(size: .zero)
    private(set) var floaters: [Floater] = []
    private(set) var turnCall: TurnCall?
    private(set) var focusedPlayerId: String?
    private(set) var isHandDown = false
    private(set) var openLands: String?
    var raisedCardId: String?
    var draggedCardId: String?
    var dragArrow: (from: CGPoint, to: CGPoint, valid: Bool)?
    var inspected: Card?
    var zone: ZoneRequest?

    @ObservationIgnored let scene = TableScene()
    @ObservationIgnored var dragPoint: CGPoint?
    @ObservationIgnored private var state: GameState?
    @ObservationIgnored private var prompt: Prompt?
    @ObservationIgnored private lazy var director = TableDirector(scene: scene)
    @ObservationIgnored private var turnTask: Task<Void, Never>?
    #if DEBUG
    @ObservationIgnored private var verifyTask: Task<Void, Never>?
    #endif

    var metrics: ScreenMetrics { ScreenMetrics(viewport: viewport, isHandTucked: isHandTucked) }

    var isPaying: Bool { prompt?.kind == .mana || prompt?.kind == .xmana }

    var isHandTucked: Bool {
        guard let hand = state?.hand, !hand.contains(where: \.choosable) else { return false }
        return isHandDown || isPaying
    }

    func lowerHand(_ down: Bool) {
        guard isHandDown != down else { return }
        isHandDown = down
        SoundBox.shared.play(.cardHover, volume: 0.4)
        relayout()
    }

    func spreadLands(_ key: String?) {
        guard openLands != key else { return }
        openLands = key
        SoundBox.shared.play(key == nil ? .panelClose : .cardHover, volume: 0.5)
        relayout()
    }

    func resize(_ viewport: TableViewport) {
        guard viewport != self.viewport, viewport.size.width > 100, viewport.size.height > 100 else { return }
        self.viewport = viewport
        relayout(animated: false)
    }

    func update(_ state: GameState?, prompt: Prompt?) {
        self.prompt = prompt
        guard let state else {
            self.state = nil
            return
        }
        if let previous = self.state, previous.gameId == state.gameId, let old = previous.stateId, let new = state.stateId, new < old {
            return
        }
        let previous = self.state.flatMap { $0.gameId == state.gameId ? $0 : nil }
        self.state = state
        if previous?.turn != state.turn { openLands = nil }
        if let raisedCardId, !state.hand.contains(where: { $0.id == raisedCardId }) { self.raisedCardId = nil }
        if let inspected, state.card(withId: inspected.id) == nil { self.inspected = nil }
        if let focusedPlayerId, state.player(withId: focusedPlayerId) == nil { self.focusedPlayerId = nil }
        let events = previous.map { GameDiff.events(from: $0, to: state) } ?? []
        #if DEBUG
        if !events.isEmpty { print("table events \(events)") }
        #endif
        relayout(animated: previous != nil, events: events)
    }

    func drag(to point: CGPoint) {
        dragPoint = point
        guard let id = draggedCardId, let layout, let placement = layout.pieces[.card(id)] else { return }
        let camera = layout.camera
        var pose = Pose(placement)
        pose.position = camera.world(at: point, depth: camera.depth(of: placement.position))
        scene.place(.card(id), at: pose)
    }

    func focus(_ playerId: String?) {
        guard focusedPlayerId != playerId else { return }
        focusedPlayerId = playerId
        SoundBox.shared.play(playerId == nil ? .panelClose : .panelOpen, volume: 0.5)
        relayout()
    }

    func relayout(animated: Bool = true, events: [TableEvent] = []) {
        guard let state, viewport.size.width > 100 else { return }
        var input = LayoutInput(state: state, viewport: viewport)
        input.promptMode = mode
        input.targetIds = Set(prompt?.kind == .target ? prompt?.targetIds ?? [] : [])
        input.focusedPlayerId = focusedPlayerId
        input.isHandTucked = isHandTucked
        input.isPaying = isPaying
        input.openLands = openLands
        input.raisedCardId = raisedCardId
        input.draggedCardId = draggedCardId
        input.dragPoint = dragPoint.map { SIMD2(Float($0.x), Float($0.y)) }
        let next = TableLayout.make(input)
        layout = next
        var themes: [String: String] = [:]
        for player in state.players {
            themes[player.id] = Self.theme(ManaIdentity.colors(of: player, in: state))
        }
        scene.setMats(next.seats.filter { !next.hiddenSeats.contains($0.key) }, themes: themes)
        director.run(next, events: events, state: state, animated: animated, held: draggedCardId, model: self)
        #if DEBUG
        verifyTask?.cancel()
        verifyTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.1))
            guard !Task.isCancelled, let self, let layout = self.layout else { return }
            self.scene.verify(layout)
        }
        #endif
    }

    var mode: Prompt.Mode? {
        guard let prompt, prompt.kind == .select else { return nil }
        if let mode = prompt.mode { return mode }
        if prompt.isPriority { return .priority }
        switch state?.step.flatMap(GameStep.init(rawValue:)) {
        case .DECLARE_ATTACKERS where state?.isMyTurn == true: return .attack
        case .DECLARE_BLOCKERS where state?.isMyTurn == false: return .block
        default: return .other
        }
    }

    func screenPoint(of id: String) -> CGPoint? {
        guard let layout else { return nil }
        if let placement = layout.pieces[.card(id)] { return layout.camera.project(placement.position) }
        if let hub = hubRect, let position = hubPosition(of: id) { return position.edge(of: hub) }
        if let index = state?.players.firstIndex(where: { $0.id == id }), let player = state?.players[index] {
            let rect = portraitRect(for: player.id)
            let isMine = player.id == (state?.me ?? state?.players.first)?.id
            return CGPoint(x: rect.midX, y: isMine ? rect.minY : hubRect == nil ? rect.minY + 46 * metrics.unit : rect.midY)
        }
        return nil
    }

    func bend(from start: CGPoint, to id: String) -> CGPoint? {
        guard let hub = hubRect, let position = hubPosition(of: id) else { return nil }
        let end = position.edge(of: hub)
        let away: CGFloat = 46 * metrics.unit
        switch position {
        case .bottom:
            return CGPoint(x: (start.x + end.x) / 2, y: hub.maxY + away)
        case .left, .right:
            let x = position == .left ? hub.minX - away : hub.maxX + away
            let crosses = position == .left ? start.x > hub.minX : start.x < hub.maxX
            return crosses ? CGPoint(x: x, y: hub.maxY + away) : CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2 - away / 2)
        case .top:
            return CGPoint(x: start.x < hub.midX ? hub.minX - away : hub.maxX + away, y: hub.minY - away / 2)
        }
    }

    var hubRect: CGRect? {
        guard let state, let layout, state.players.count > 2, focusedPlayerId == nil else { return nil }
        return metrics.hubRect(around: layout.camera.project(TableLayout.hubCentre))
    }

    func hubPosition(of playerId: String) -> HubPosition? {
        guard let state else { return nil }
        let ordered = TableLayout.order(state.players)
        return zip(ordered, HubPosition.positions(ordered.count)).first { $0.0.id == playerId }?.1
    }

    func portraitRect(for playerId: String) -> CGRect {
        guard let state, let layout else { return .zero }
        let metrics = metrics
        if let hub = hubRect, playerId != (state.me ?? state.players.first)?.id {
            return hubPosition(of: playerId).map { metrics.hubSeat($0, in: hub) } ?? .zero
        }
        if playerId == (state.me ?? state.players.first)?.id { return metrics.portraitRect }
        let others = Array(TableLayout.order(state.players).dropFirst())
        guard let index = others.firstIndex(where: { $0.id == playerId }), let seat = layout.seats[playerId] else { return .zero }
        return metrics.opponentRect(index: index, of: others.count, projectedX: layout.camera.project(seat.origin).x)
    }

    func float(_ text: String, at point: CGPoint, color: Color, size: CGFloat = 26) {
        let floater = Floater(point: point, text: text, color: color, size: size)
        floaters.append(floater)
        if floaters.count > 12 { floaters.removeFirst() }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            self?.floaters.removeAll { $0.id == floater.id }
        }
    }

    func callTurn(_ call: TurnCall) {
        turnCall = call
        turnTask?.cancel()
        turnTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.4))
            guard !Task.isCancelled else { return }
            self?.turnCall = nil
        }
    }

    private static func theme(_ colors: [String]) -> String {
        if colors.count > 1 { return "prism" }
        return ["W": "dawn", "U": "tide", "B": "gloom", "R": "ember", "G": "grove"][colors.first ?? ""] ?? "slate"
    }
}

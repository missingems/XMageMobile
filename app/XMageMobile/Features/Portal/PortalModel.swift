import SwiftUI

@Observable
final class PortalModel: TableOverlaySource {
    private(set) var frame = PortalFrame(CGSize(width: 951, height: 669))
    private(set) var mine: [PortalPieceItem] = []
    private(set) var theirs: [PortalPieceItem] = []
    private(set) var myLands: [PortalLandItem] = []
    private(set) var theirLands: [PortalLandItem] = []
    private(set) var piles: [PortalPileItem] = []
    private(set) var hand: [PortalHandItem] = []
    private(set) var stack: [PortalStackItem] = []
    private(set) var me: PortalSeatItem?
    private(set) var them: PortalSeatItem?
    private(set) var arrows: [PortalArrowItem] = []
    private(set) var marker: CGRect?
    private(set) var orb = PortalOrb()
    private(set) var fan: [PortalFanEntry] = []
    private(set) var isThinking = false
    private(set) var isMyTurn = true
    private(set) var waitingSince = Date.now
    private(set) var pool = ManaPool()
    private(set) var canPayPool = false
    private(set) var targetsHand: Set<String> = []
    private(set) var isPaying = false
    private(set) var turnCall: TurnCall?
    private(set) var hits: [PortalHit] = []
    private(set) var shakes = 0
    private(set) var named: String?
    var raised: String?
    var inspected: Card?
    var zone: ZoneRequest?
    var floaters: [Floater] { [] }
    var isFanned = false {
        didSet {
            guard isFanned != oldValue else { return }
            refreshOrb()
        }
    }

    let drag = PortalDrag()

    @ObservationIgnored private(set) var state: GameState?
    private(set) var prompt: Prompt?
    @ObservationIgnored private var skip: SkipTarget?
    @ObservationIgnored private var clocks: [String: GameClock] = [:]
    @ObservationIgnored private(set) var spots: [String: CGPoint] = [:]
    @ObservationIgnored private var slots: [String: PortalSlot] = [:]
    @ObservationIgnored private var preview: PortalSlot?
    @ObservationIgnored private var moving: (id: String, slot: PortalSlot)?
    @ObservationIgnored private var dropped: [String: PortalSlot] = [:]
    @ObservationIgnored private var startingLife = 20
    @ObservationIgnored private var director = PortalDirector()
    @ObservationIgnored private var turnTask: Task<Void, Never>?
    @ObservationIgnored private var nameTask: Task<Void, Never>?

    var mode: Prompt.Mode? { prompt?.selectMode(in: state) }

    func resize(_ size: CGSize) {
        guard size.width > 100, size.height > 100, CGSize(width: frame.w, height: frame.h) != size else { return }
        frame = PortalFrame(size)
        hits = []
        rebuild(animated: false)
    }

    func update(state next: GameState?, prompt: Prompt?, skip: SkipTarget?, clocks: [String: GameClock]) {
        let promptChanged = self.prompt?.id != prompt?.id
        if self.prompt != prompt { self.prompt = prompt }
        self.skip = skip
        self.clocks = clocks
        if promptChanged {
            isFanned = false
            if prompt != nil { setThinking(false, since: .now) }
        }
        guard let next else {
            state = nil
            return
        }
        if let previous = state, previous.gameId == next.gameId, let old = previous.stateId, let new = next.stateId, new < old {
            return
        }
        let previous = state.flatMap { $0.gameId == next.gameId ? $0 : nil }
        if previous == nil {
            slots = [:]
            dropped = [:]
            startingLife = 20
            raised = nil
            inspected = nil
            zone = nil
        }
        state = next
        startingLife = max(startingLife, next.isCommander ? 40 : 20, next.turn <= 1 ? next.players.map(\.life).max() ?? 0 : 0)
        let events = previous.map { GameDiff.events(from: $0, to: next) } ?? []
        for case let .renamed(from, to) in events {
            if let slot = dropped.removeValue(forKey: from) { dropped[to] = slot }
            if let slot = slots.removeValue(forKey: from) { slots[to] = slot }
        }
        if let raised, !next.hand.contains(where: { $0.id == raised }) { self.raised = nil }
        if let inspected, next.card(withId: inspected.id) == nil { self.inspected = nil }
        rebuild(animated: previous != nil)
        director.run(events, state: next, model: self)
    }

    func setThinking(_ thinking: Bool, since: Date) {
        if thinking { waitingSince = since }
        guard isThinking != thinking else { return }
        isThinking = thinking
        refreshOrb()
    }

    private func refreshOrb() {
        guard let state else { return }
        let next = PortalOrb.make(prompt: prompt, mode: mode, state: state, skip: skip, isThinking: isThinking,
                                  isFanned: isFanned, previous: orb)
        if orb != next { orb = next }
    }

    func drop(_ id: String, at slot: PortalSlot) {
        dropped[id] = slot
    }

    func place(_ id: String, at slot: PortalSlot) {
        slots[id] = slot
    }

    func preview(_ slot: PortalSlot?, moving next: (id: String, slot: PortalSlot)?) {
        guard preview != slot || moving?.id != next?.id || moving?.slot != next?.slot else { return }
        preview = slot
        moving = next
        rebuild(animated: true)
    }

    func grid(mine isMine: Bool, adding: Int = 0) -> PortalGrid {
        PortalGrid.make(count: (isMine ? mine : theirs).count + adding, isBusy: !(state?.stack.isEmpty ?? true))
    }

    func rebuild(animated: Bool) {
        guard let state else { return }
        var saved = slots
        for (id, slot) in dropped where saved[id] == nil {
            saved[id] = slot
        }
        let contents = PortalLayout.make(PortalLayoutInput(state: state, prompt: prompt, mode: mode, frame: frame, saved: saved,
                                                           moving: moving, preview: preview, clocks: clocks, startingLife: startingLife))
        spots = contents.spots
        if preview == nil, moving == nil {
            slots = contents.slots
            for id in contents.slots.keys where !state.hand.contains(where: { $0.id == id }) && !state.stack.contains(where: { $0.id == id }) {
                dropped[id] = nil
            }
        }
        withAnimation(animated ? .spring(duration: 0.35, bounce: 0.15) : nil) {
            set(\.mine, contents.mine)
            set(\.theirs, contents.theirs)
            set(\.myLands, contents.myLands)
            set(\.theirLands, contents.theirLands)
            set(\.piles, contents.piles)
            set(\.hand, contents.hand)
            set(\.stack, contents.stack)
            set(\.me, contents.me)
            set(\.them, contents.them)
            set(\.arrows, contents.arrows)
            set(\.marker, contents.marker)
            set(\.isMyTurn, state.isMyTurn)
            set(\.fan, PortalFanEntry.entries(myTurn: state.isMyTurn, now: TurnPhase(step: state.step)))
            set(\.pool, state.me?.manaPool ?? ManaPool())
            set(\.isPaying, prompt?.kind == .mana || prompt?.kind == .xmana)
            set(\.canPayPool, prompt?.kind == .mana || prompt?.kind == .xmana)
            set(\.targetsHand, Set(contents.hand.filter { $0.outline == .target }.map(\.id)))
            refreshOrb()
        }
    }

    private func set<Value: Equatable>(_ path: ReferenceWritableKeyPath<PortalModel, Value>, _ value: Value) {
        if self[keyPath: path] != value { self[keyPath: path] = value }
    }

    func burst(at id: String, amount: Int) {
        guard let at = spots[id] else { return }
        let hit = PortalHit(at: at, amount: amount)
        hits.append(hit)
        if hits.count > 8 { hits.removeFirst() }
        if amount > 0 { shakes += 1 }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.3))
            self?.hits.removeAll { $0.id == hit.id }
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

    func tell(_ playerId: String) {
        nameTask?.cancel()
        withAnimation(.smooth(duration: 0.25)) { named = named == playerId ? nil : playerId }
        nameTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            withAnimation(.smooth(duration: 0.25)) { self?.named = nil }
        }
    }
}

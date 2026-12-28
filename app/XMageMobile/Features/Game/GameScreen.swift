import SwiftUI

struct GameScreen: View {
    @Environment(GameStore.self) private var store

    @State private var model = TableModel()
    @State private var input = TableInput()
    @State private var showsLog = false
    @State private var showsChat = false
    @State private var confirmsConcede = false
    @State private var seenReveals: Set<String> = []
    @State private var peek: RevealedGroup?
    @State private var talk: ChatMessage?
    @State private var insets = EdgeInsets()

    var body: some View {
        ZStack {
            Theme.night.ignoresSafeArea()
            Color.clear
                .onGeometryChange(for: EdgeInsets.self, of: \.safeAreaInsets) { insets = $0 }
            GeometryReader { proxy in
                ZStack {
                    TableSurface(model: model, input: input, isCovered: store.matchSheet != nil)
                    if let state = store.game {
                        hud(state)
                        overlays(state)
                    } else {
                        ProgressView("Shuffling up…")
                            .tint(.white)
                            .foregroundStyle(.white)
                    }
                }
                .coordinateSpace(.named("table"))
                .onAppear {
                    input.store = store
                    input.model = model
                }
                .onChange(of: TableViewport(proxy: proxy, insets: insets), initial: true) { _, viewport in
                    #if DEBUG
                    print("table viewport \(viewport)")
                    #endif
                    model.resize(viewport.applyingDebugShape())
                    model.update(store.game, prompt: store.prompt)
                }
            }
            .frame(maxWidth: debugSize?.width, maxHeight: debugSize?.height)
            .ignoresSafeArea()
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onChange(of: store.game) { model.update(store.game, prompt: store.prompt) }
        .onChange(of: store.prompt?.id) {
            model.update(store.game, prompt: store.prompt)
            input.promptChanged()
        }
        .onChange(of: store.game?.revealed?.map(\.signature) ?? []) { _, signatures in
            let fresh = (store.game?.revealed ?? []).filter { !seenReveals.contains($0.signature) }
            seenReveals.formUnion(signatures)
            if let newest = fresh.last { peek = newest }
        }
        .task(id: peek?.signature) {
            guard peek != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            peek = nil
        }
        .task(id: store.latestTalk?.id) {
            guard let line = store.latestTalk else {
                talk = nil
                return
            }
            talk = line
            SoundBox.shared.play(.chatPop, volume: 0.6)
            try? await Task.sleep(for: .seconds(4.5))
            guard !Task.isCancelled else { return }
            talk = nil
        }
        .fullScreenCover(item: sideSheet) { sheet in
            Group {
                switch sheet {
                case let .sideboard(session):
                    SideboardView(session: session)
                default:
                    NextGameWaitView(onLeave: store.leaveGame)
                }
            }
            .overlay { ConnectionLostOverlay() }
            .statusBarHidden()
            .persistentSystemOverlays(.hidden)
        }
        .sheet(isPresented: $showsLog) {
            GameLogView(lines: store.log)
                .presentationDetents([.medium, .large])
        }
        .confirmationDialog("Concede this game?", isPresented: $confirmsConcede, titleVisibility: .visible) {
            Button("Concede", role: .destructive) { store.concede() }
        }
    }

    private var sideSheet: Binding<MatchSheet?> {
        Binding {
            if case .result = store.matchSheet { return nil }
            return store.matchSheet
        } set: {
            if $0 == nil { store.matchSheet = nil }
        }
    }

    private var debugSize: CGSize? {
        TableViewport.debugShape
    }

    private func hud(_ state: GameState) -> some View {
        let metrics = model.metrics
        let unit = metrics.unit
        let viewport = model.viewport
        let actions = DockActions.make(prompt: store.prompt, mode: model.mode, state: state)
        let raised = state.hand.first { $0.id == model.raisedCardId }
        let line = raised.map { $0.isActionable && store.prompt != nil ? "Tap again or drag up to play \($0.name)" : "Hold to read \($0.name)" }
            ?? PromptPhrase.line(prompt: store.prompt, mode: model.mode, state: state, waiting: store.waitingText)
        let centre = model.layout?.camera.project([0, 0, 0]).y ?? viewport.height / 2
        let fighting = !state.combat.isEmpty || model.mode == .attack || model.mode == .block
        let hub = model.hubRect
        let lineWidth = fighting ? 150 * unit : viewport.width * 0.46
        let lineX = fighting ? metrics.leading + lineWidth / 2 : viewport.verticalFold.map { $0.minX / 2 } ?? viewport.width / 2
        let hintX = hub?.midX ?? lineX
        let hintY = hub.map { viewport.verticalFold == nil ? viewport.height - metrics.handPeek - viewport.insetBottom - 25 * unit : $0.maxY + 20 * unit } ?? centre
        return ZStack(alignment: .topLeading) {
            Color.clear.allowsHitTesting(false)
            ForEach(TableArrows.make(model: model, state: state), id: \.self) { arrow in
                ArrowShape(arrow: arrow)
            }
            ZStack {
                if let line, model.draggedCardId == nil, model.focusedPlayerId == nil {
                    PromptLine(text: line, unit: unit)
                        .frame(maxWidth: hub == nil ? lineWidth : (viewport.verticalFold == nil ? 300 : 180) * unit)
                        .position(x: hintX, y: hintY)
                        .id(line)
                        .transition(.opacity)
                }
            }
            .animation(.snappy(duration: 0.2), value: line)
            .allowsHitTesting(false)
            if let banner = store.banner {
                PromptLine(text: banner, unit: unit)
                    .frame(maxWidth: viewport.width * 0.6)
                    .position(x: viewport.width / 2, y: metrics.topBand + 34 * unit)
                    .allowsHitTesting(false)
            }
            if let hub {
                TableHub(state: state, size: hub.size, wing: metrics.hubWing, unit: metrics.hubUnit, onPick: pick)
                    .offset(x: hub.minX, y: hub.minY)
            } else {
                PhaseStrip(state: state, unit: unit)
                    .fixedSize()
                    .position(x: metrics.leading + 62 * unit, y: viewport.insetTop + (state.opponents.count > 1 ? 92 : 24) * unit)
                    .allowsHitTesting(false)
            }
            if let drag = TableArrows.dragged(model) {
                ArrowShape(arrow: drag)
            }
            ForEach(state.players.filter { hub == nil || $0.id == (state.me ?? state.players.first)?.id }) { player in
                badge(player, state: state)
            }
            HStack(spacing: 8 * unit) {
                if model.focusedPlayerId != nil {
                    Button {
                        model.focus(nil)
                    } label: {
                        RoundIcon(symbol: "arrow.uturn.backward", unit: unit)
                    }
                    .accessibilityLabel("Back to the whole table")
                }
                Button {
                    SoundBox.shared.play(.panelOpen)
                    showsChat.toggle()
                } label: {
                    RoundIcon(symbol: "bubble.fill", unit: unit)
                        .overlay(alignment: .topTrailing) { ChatBadge(channel: .game) }
                }
                .accessibilityLabel("Chat")
                TableMenuButton(unit: unit, revealed: state.revealed ?? [], onLog: { showsLog = true },
                                onConcede: { confirmsConcede = true }, onReveal: reveal)
            }
            .fixedSize()
            .frame(width: viewport.width - metrics.topTrailing, height: 40 * unit, alignment: .trailing)
            .offset(y: viewport.insetTop + 3)
            if state.stack.count > 1 {
                StackTray(cards: state.stack, unit: unit) { model.inspected = $0 }
                    .fixedSize()
                    .frame(width: viewport.width - metrics.trailing, alignment: .trailing)
                    .offset(y: viewport.insetTop + 46 * unit)
            }
            if let me = state.me, !me.manaPool.isEmpty {
                ManaPoolChips(pool: me.manaPool, canPay: store.prompt?.kind == .mana || store.prompt?.kind == .xmana, onPay: store.payMana)
                    .fixedSize()
                    .position(x: viewport.width / 2, y: viewport.height - metrics.handPeek - 26 * unit)
            }
            ActionDock(actions: actions, width: metrics.dockWidth, unit: unit, canUndo: store.prompt?.kind == .mana, perform: perform)
                .frame(width: metrics.dockRect.width, height: metrics.dockRect.height, alignment: .bottomTrailing)
                .offset(x: metrics.dockRect.minX, y: metrics.dockRect.minY)
        }
    }

    private func pick(_ player: Player) {
        if player.choosable {
            store.choosePlayer(player)
        } else if !player.isYou, (store.game?.opponents.count ?? 0) > 1 {
            model.focus(model.focusedPlayerId == player.id ? nil : player.id)
        }
    }

    private func badge(_ player: Player, state: GameState) -> some View {
        let isMine = player.id == (state.me ?? state.players.first)?.id
        let rect = model.portraitRect(for: player.id)
        return PlayerBadge(player: player, state: state, isMine: isMine, unit: model.metrics.unit,
                           isFocused: model.focusedPlayerId == player.id) {
            pick(player)
        }
        .frame(width: rect.width, height: rect.height, alignment: isMine ? .bottomLeading : .top)
        .offset(x: rect.minX, y: rect.minY)
        .overlay(alignment: .topLeading) {
            if let talk, talk.user == player.name || (isMine && talk.isMine) {
                TalkBubble(message: talk, unit: model.metrics.unit)
                    .offset(x: isMine ? rect.minX + 12 : state.opponents.count > 1 ? rect.minX : rect.maxX + 6,
                            y: isMine ? rect.minY - 40 * model.metrics.unit : state.opponents.count > 1 ? rect.maxY + 24 * model.metrics.unit : rect.minY + 4)
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
    }

    private func overlays(_ state: GameState) -> some View {
        let viewport = model.viewport
        return ZStack {
            ForEach(model.floaters) { floater in
                FloaterLabel(floater: floater, unit: model.metrics.unit)
            }
            if let call = model.turnCall, call.mine || model.hubRect == nil {
                TurnRibbon(call: call, unit: model.metrics.unit)
                    .id(call.id)
                    .position(x: viewport.verticalFold.map { $0.minX / 2 } ?? viewport.width / 2, y: viewport.height * 0.4)
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.7).combined(with: .opacity))
            }
            if let peek, model.inspected == nil, model.zone == nil {
                RevealPeek(group: peek, unit: model.metrics.unit) { reveal(peek) }
                    .fixedSize()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, model.metrics.leading)
                    .padding(.top, viewport.insetTop + 60 * model.metrics.unit)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
            if let card = model.inspected {
                Theme.ink.opacity(0.35)
                    .contentShape(.rect)
                    .onTapGesture { model.inspected = nil }
                    .accessibilityLabel("Close card")
                    .accessibilityAddTraits(.isButton)
                InspectCard(card: card, height: viewport.height, actionTitle: actionTitle(card)) {
                    model.inspected = nil
                    model.zone = nil
                    store.activate(card)
                }
                .padding(.trailing, model.metrics.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
            if let zone = model.zone, model.inspected == nil {
                Theme.ink.opacity(0.45)
                    .contentShape(.rect)
                    .onTapGesture { model.zone = nil }
                    .accessibilityHidden(true)
                ZoneBrowser(request: zone, height: viewport.height,
                            canAct: { $0.isActionable && store.prompt != nil },
                            onPick: { card in
                                model.zone = nil
                                store.activate(card)
                            },
                            onInspect: { model.inspected = $0 },
                            onClose: { model.zone = nil })
            }
            if showsChat {
                ChatDrawer(channel: .game) { showsChat = false }
                    .transition(.move(edge: .trailing))
            }
            if case let .result(result) = store.matchSheet {
                GameOverView(result: result, onRematch: store.isOnlineMatch ? nil : { store.rematch() }, onLeave: store.leaveGame)
            }
        }
        .animation(.snappy(duration: 0.25), value: model.inspected?.id)
        .animation(.snappy(duration: 0.25), value: model.zone?.id)
        .animation(.snappy(duration: 0.25), value: peek?.signature)
        .animation(.snappy(duration: 0.25), value: model.turnCall)
        .animation(.snappy(duration: 0.25), value: showsChat)
    }

    private func actionTitle(_ card: Card) -> String? {
        guard card.isActionable, store.prompt != nil else { return nil }
        return card.choosable ? "Choose" : "Play"
    }

    private func reveal(_ group: RevealedGroup) {
        peek = nil
        model.zone = ZoneRequest(title: group.heading, cards: group.cards)
    }

    private func perform(_ command: DockAction.Command) {
        switch command {
        case .done: store.done()
        case let .answer(value): store.answer(value)
        case .special: store.special()
        case .reopen: store.reopenPrompt()
        case let .perform(action): store.perform(action)
        case .none: break
        }
    }
}

import SwiftUI

struct GameScreen: View {
    @Environment(GameStore.self) private var store

    @State private var model = TableModel()
    @State private var input = TableInput()
    @State private var showsLog = false
    @State private var showsChat = false
    @State private var confirmsConcede = false
    @State private var seenReveals: Set<String> = []
    @State private var talk: ChatMessage?

    var body: some View {
        @Bindable var store = store
        ZStack {
            Theme.night.ignoresSafeArea()
            GeometryReader { proxy in
                ZStack {
                    TableSurface(model: model, input: input)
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
                .onChange(of: TableViewport(proxy: proxy), initial: true) { _, viewport in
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
            if let newest = fresh.last, store.presentedPrompt == nil, model.zone == nil {
                reveal(newest)
            }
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
        .sheet(item: $store.presentedPrompt) { prompt in
            PromptSheet(prompt: prompt)
        }
        .sheet(item: sideSheet) { sheet in
            switch sheet {
            case let .sideboard(session):
                SideboardView(session: session)
            default:
                NextGameWaitView(onLeave: store.leaveGame)
            }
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
        let line = PromptPhrase.line(prompt: store.prompt, mode: model.mode, state: state, waiting: store.waitingText)
        let centre = model.layout?.camera.project([0, 0, 0]).y ?? viewport.height / 2
        let lineX = viewport.verticalFold.map { ($0.minX) / 2 } ?? viewport.width / 2
        return ZStack(alignment: .topLeading) {
            Color.clear.allowsHitTesting(false)
            ForEach(TableArrows.make(model: model, state: state), id: \.self) { arrow in
                ArrowShape(arrow: arrow)
            }
            if let line, model.draggedCardId == nil, model.focusedPlayerId == nil {
                PromptLine(text: line, unit: unit)
                    .frame(maxWidth: viewport.width * 0.46)
                    .position(x: lineX, y: centre)
                    .allowsHitTesting(false)
            }
            if let banner = store.banner {
                PromptLine(text: banner, unit: unit)
                    .frame(maxWidth: viewport.width * 0.6)
                    .position(x: viewport.width / 2, y: metrics.topBand + 34 * unit)
                    .allowsHitTesting(false)
            }
            PhaseStrip(state: state, unit: unit)
                .fixedSize()
                .padding(.leading, metrics.leading)
                .padding(.top, viewport.insetTop + 3)
                .opacity(state.opponents.count > 1 ? 0 : 1)
            ForEach(state.players) { player in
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
                }
                .accessibilityLabel("Chat")
                TableMenuButton(unit: unit, revealed: state.revealed ?? [], onLog: { showsLog = true },
                                onConcede: { confirmsConcede = true }, onReveal: reveal)
            }
            .fixedSize()
            .frame(width: viewport.width - metrics.trailing, height: 40 * unit, alignment: .trailing)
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
        .animation(.snappy(duration: 0.2), value: line)
    }

    private func badge(_ player: Player, state: GameState) -> some View {
        let isMine = player.id == (state.me ?? state.players.first)?.id
        let rect = model.portraitRect(for: player.id)
        return PlayerBadge(player: player, state: state, isMine: isMine, unit: model.metrics.unit,
                           isFocused: model.focusedPlayerId == player.id) {
            if player.choosable {
                store.choosePlayer(player)
            } else if !isMine, state.opponents.count > 1 {
                model.focus(model.focusedPlayerId == player.id ? nil : player.id)
            }
        }
        .frame(width: rect.width, height: rect.height, alignment: isMine ? .bottomLeading : .top)
        .offset(x: rect.minX, y: rect.minY)
        .overlay(alignment: .topLeading) {
            if let talk, talk.user == player.name || (isMine && talk.isMine) {
                TalkBubble(message: talk, unit: model.metrics.unit)
                    .offset(x: rect.minX + 12, y: isMine ? rect.minY - 40 * model.metrics.unit : rect.maxY + 14)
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
            if let call = model.turnCall {
                TurnRibbon(call: call, unit: model.metrics.unit)
                    .id(call.id)
                    .position(x: viewport.verticalFold.map { $0.minX / 2 } ?? viewport.width / 2, y: viewport.height * 0.4)
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.7).combined(with: .opacity))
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
                TableChatPanel(unit: model.metrics.unit) { showsChat = false }
                    .padding(.trailing, model.metrics.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .transition(.move(edge: .trailing))
            }
            if case let .result(result) = store.matchSheet {
                GameOverView(result: result, onRematch: store.isOnlineMatch ? nil : { store.rematch() }, onLeave: store.leaveGame)
            }
        }
        .animation(.snappy(duration: 0.25), value: model.inspected?.id)
        .animation(.snappy(duration: 0.25), value: model.zone?.id)
        .animation(.snappy(duration: 0.25), value: model.turnCall)
        .animation(.snappy(duration: 0.25), value: showsChat)
    }

    private func actionTitle(_ card: Card) -> String? {
        guard card.isActionable, store.prompt != nil else { return nil }
        return card.choosable ? "Choose" : "Play"
    }

    private func reveal(_ group: RevealedGroup) {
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

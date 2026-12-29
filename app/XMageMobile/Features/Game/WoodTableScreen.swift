import SwiftUI

struct WoodTableScreen: View {
    let table: LazyWoodTable
    let chrome: GameChrome

    @Environment(GameStore.self) private var store
    @State private var insets = EdgeInsets()

    private var model: TableModel { table.model }
    private var input: TableInput { table.input }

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
                        GameOverlays(source: model, chrome: chrome, height: model.viewport.height, unit: model.metrics.unit,
                                     leading: model.metrics.leading, trailing: model.metrics.trailing,
                                     top: model.viewport.insetTop + 60 * model.metrics.unit,
                                     ribbon: CGPoint(x: model.viewport.verticalFold.map { $0.minX / 2 } ?? model.viewport.width / 2,
                                                     y: model.viewport.height * 0.4),
                                     hasHub: model.hubRect != nil)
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
            .frame(maxWidth: TableViewport.debugShape?.width, maxHeight: TableViewport.debugShape?.height)
            .ignoresSafeArea()
        }
        .onChange(of: store.game) { model.update(store.game, prompt: store.prompt) }
        .onChange(of: store.prompt?.id) {
            model.update(store.game, prompt: store.prompt)
            input.promptChanged()
        }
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
        let hintY = hub.map { $0.maxY + (viewport.verticalFold == nil ? 16 : 24) * unit } ?? centre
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
                    chrome.showsChat.toggle()
                } label: {
                    RoundIcon(symbol: "bubble.fill", unit: unit)
                        .overlay(alignment: .topTrailing) { ChatBadge(channel: .game) }
                }
                .accessibilityLabel("Chat")
                TableMenuButton(unit: unit, revealed: state.revealed ?? [], onLog: { chrome.showsLog = true },
                                onConcede: { chrome.confirmsConcede = true }, onLeave: { chrome.confirmsLeave = true }, onReveal: { chrome.reveal($0, in: model) })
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
                    .position(x: hintX, y: hintY + 28 * unit)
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
        return PlayerBadge(player: player, state: state, isMine: isMine, clock: store.clock(for: player), unit: model.metrics.unit,
                           isFocused: model.focusedPlayerId == player.id) {
            pick(player)
        }
        .frame(width: rect.width, height: rect.height, alignment: isMine ? .bottomLeading : .top)
        .offset(x: rect.minX, y: rect.minY)
        .overlay(alignment: .topLeading) {
            if let talk = chrome.talk, talk.user == player.name || (isMine && talk.isMine) {
                TalkBubble(message: talk, unit: model.metrics.unit)
                    .offset(x: isMine ? rect.minX + 12 : state.opponents.count > 1 ? rect.minX : rect.maxX + 6,
                            y: isMine ? rect.minY - 40 * model.metrics.unit : state.opponents.count > 1 ? rect.maxY + 24 * model.metrics.unit : rect.minY + 4)
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
    }

    private func perform(_ command: DockAction.Command) {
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
}

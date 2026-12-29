import SwiftUI

struct PortalScreen: View {
    let table: LazyPortalTable
    let chrome: GameChrome

    @Environment(GameStore.self) private var store

    private var model: PortalModel { table.model }
    private var touch: PortalTouch { table.touch }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                PortalTable(model: model, touch: touch, chrome: chrome, revealed: store.game?.revealed ?? [])
                if let state = store.game {
                    hud(state)
                    let frame = model.frame
                    let unit = max(frame.k, 0.8)
                    GameOverlays(source: model, chrome: chrome, height: frame.h, unit: unit, leading: 16, trailing: 16, top: 90 * unit,
                                 ribbon: CGPoint(x: frame.w / 2, y: frame.h * 0.4), hasHub: false, isPortal: true)
                }
            }
            .onAppear { touch.store = store }
            .onChange(of: proxy.size, initial: true) { _, size in
                model.resize(size)
                refresh()
            }
        }
        .frame(maxWidth: TableViewport.debugShape?.width, maxHeight: TableViewport.debugShape?.height)
        .ignoresSafeArea()
        .background(Color.black.ignoresSafeArea())
        .onChange(of: store.game) { refresh() }
        .onChange(of: store.prompt?.id) {
            touch.cancel()
            refresh()
            touch.promptChanged()
        }
        .onChange(of: store.skipTarget) { refresh() }
        .onChange(of: store.result == nil) { refresh() }
        .task(id: store.result == nil ? store.waitingSince : nil) {
            guard store.result == nil, let since = store.waitingSince else {
                model.setThinking(false, since: .now)
                return
            }
            let wait = 0.8 - Date.now.timeIntervalSince(since)
            if wait > 0 {
                model.setThinking(false, since: since)
                try? await Task.sleep(for: .seconds(wait))
            }
            guard !Task.isCancelled, store.prompt == nil, store.result == nil else { return }
            model.setThinking(true, since: since)
        }
        #if DEBUG
        .task {
            guard UserDefaults.standard.bool(forKey: "portalFan") else { return }
            try? await Task.sleep(for: .seconds(1))
            model.isFanned = true
        }
        #endif
    }

    private func refresh() {
        var clocks: [String: GameClock] = [:]
        for player in store.game?.players ?? [] {
            clocks[player.id] = store.clock(for: player)
        }
        model.update(state: store.game, prompt: store.prompt, skip: store.skipTarget, clocks: clocks)
    }

    private func hud(_ state: GameState) -> some View {
        let frame = model.frame
        let k = frame.k
        return ZStack {
            if let banner = store.banner {
                PromptLine(text: banner, unit: max(k, 0.8))
                    .frame(maxWidth: frame.w * 0.5)
                    .position(x: frame.w / 2, y: 80 * k)
                    .allowsHitTesting(false)
            }
            if !model.pool.isEmpty {
                ManaPoolChips(pool: model.pool, canPay: model.canPayPool, onPay: store.payMana)
                    .fixedSize()
                    .position(x: frame.spot(PortalLayout.orb.x, PortalLayout.orb.up).x - 10 * k,
                              y: frame.spot(PortalLayout.orb.x, PortalLayout.orb.up).y - 88 * k)
            }
            if let talk = chrome.talk, let me = state.me ?? state.players.first {
                let mine = talk.isMine || talk.user == me.name
                TalkBubble(message: talk, unit: max(k, 0.8))
                    .position(x: frame.w / 2 - (mine ? 330 : 240) * k, y: mine ? frame.h / 2 + 170 * k : frame.h / 2 - 180 * k)
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.2), value: chrome.talk?.id)
    }
}

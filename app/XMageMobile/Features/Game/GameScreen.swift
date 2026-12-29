import SwiftUI

struct GameScreen: View {
    @Environment(GameStore.self) private var store

    @State private var wood = LazyWoodTable()
    @State private var portal = LazyPortalTable()
    @State private var chrome = GameChrome()
    @State private var seenReveals: Set<String> = []

    var body: some View {
        @Bindable var chrome = chrome
        ZStack {
            if let players = store.game?.players.count {
                if players == 2 {
                    PortalScreen(table: portal, chrome: chrome)
                } else {
                    WoodTableScreen(table: wood, chrome: chrome)
                }
            } else {
                Theme.night.ignoresSafeArea()
                ProgressView("Shuffling up…")
                    .tint(.white)
                    .foregroundStyle(.white)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onChange(of: store.game?.revealed?.map(\.signature) ?? []) { _, signatures in
            let fresh = (store.game?.revealed ?? []).filter { !seenReveals.contains($0.signature) }
            seenReveals.formUnion(signatures)
            if let newest = fresh.last { chrome.peek = newest }
        }
        .task(id: chrome.peek?.signature) {
            guard chrome.peek != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            chrome.peek = nil
        }
        .task(id: store.latestTalk?.id) {
            guard let line = store.latestTalk else {
                chrome.talk = nil
                return
            }
            chrome.talk = line
            SoundBox.shared.play(.chatPop, volume: 0.6)
            try? await Task.sleep(for: .seconds(4.5))
            guard !Task.isCancelled else { return }
            chrome.talk = nil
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
        .sheet(isPresented: $chrome.showsLog) {
            GameLogView(lines: store.log)
                .presentationDetents([.medium, .large])
        }
        .alert("Concede this game?", isPresented: $chrome.confirmsConcede) {
            Button("Concede", role: .destructive) { store.concede() }
            Button("Keep Playing", role: .cancel) {}
        }
        .leaveMatchAlert(isPresented: $chrome.confirmsLeave, onLeave: store.leaveGame)
    }

    private var sideSheet: Binding<MatchSheet?> {
        Binding {
            if case .result = store.matchSheet { return nil }
            return store.matchSheet
        } set: {
            if $0 == nil { store.matchSheet = nil }
        }
    }
}

import SwiftUI

struct BrowserView: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var size
    @State private var visibility = NavigationSplitViewVisibility.all
    @State private var asksForAlerts = false

    var body: some View {
        @Bindable var router = router
        NavigationSplitView(columnVisibility: $visibility) {
            Sidebar()
        } detail: {
            if size == .regular {
                BrowserColumns()
            } else {
                BrowserStack()
            }
        }
        .tint(.blue)
        .overlay(alignment: .bottom) { notice }
        .animation(.smooth(duration: 0.3), value: store.banner)
        .sheet(item: $router.sheet) { sheet in
            Group {
                switch sheet {
                case .welcome: WelcomeSheet()
                case .newTable: NewTableSheet()
                case .importDeck: ImportDeckSheet()
                }
            }
            .tint(.blue)
        }
        .modifier(BrowserAlerts())
        .onChange(of: router.place == .chat, initial: true) { _, on in store.watchLobbyChat(on) }
        .onDisappear { store.watchLobbyChat(false) }
        .onChange(of: size) { _, size in
            if size == .regular, router.place == nil { router.place = .allTables }
        }
        .onChange(of: store.waitingTable?.id) { old, new in
            if let old, new != old { router.left(old) }
            if let table = store.waitingTable, table.id != old { router.seated(at: table) }
        }
        .onChange(of: store.waitingTable?.id, initial: true) { _, id in
            if id != nil, TurnAlerts.shared.shouldPrime { asksForAlerts = true }
        }
        .onAppear { if let table = store.waitingTable { router.seated(at: table) } }
        .alert("Get an alert when it’s your turn?", isPresented: $asksForAlerts) {
            Button("Allow") { Task { await TurnAlerts.shared.request() } }
            Button("Not Now", role: .cancel) { TurnAlerts.shared.dontAskAgain() }
        }
    }

    @ViewBuilder
    private var notice: some View {
        if let banner = store.banner {
            Text(banner)
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassEffect()
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

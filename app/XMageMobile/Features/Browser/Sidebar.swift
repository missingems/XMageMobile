import SwiftUI

struct Sidebar: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        @Bindable var router = router
        let tables = store.tables(with: router.draft)
        let counts = Dictionary(grouping: tables, by: \.deckType).mapValues(\.count)
        List(selection: $router.place) {
            Label("All Tables", systemImage: "square.grid.2x2").badge(tables.count).tag(Place.allTables)
            if store.waitingTable != nil {
                Label("Your Table", systemImage: "play.circle").tag(Place.yourTable)
            }
            Section("Magic") {
                ForEach(store.sidebarFormats(tables), id: \.self) { format in
                    Label(OnlineTable.formatName(format), systemImage: "folder").badge(counts[format] ?? 0).tag(Place.format(format))
                }
                Label("Ranking", systemImage: "list.number").tag(Place.ranking)
            }
            Section {
                Label("Decks", systemImage: "rectangle.stack").tag(Place.decks)
                Label("Chat", systemImage: "bubble.left.and.bubble.right")
                    .badge(ChatReads.shared.unread(store.lobbyChat, in: .lobby)).tag(Place.chat)
                Label("Settings", systemImage: "gearshape").tag(Place.settings)
            }
        }
        .navigationTitle("Play")
        .toolbarTitleDisplayMode(.inlineLarge)
        .navigationSplitViewColumnWidth(248)
        .toolbar { ToolbarItem(placement: .primaryAction) { NewTableButton() } }
    }
}

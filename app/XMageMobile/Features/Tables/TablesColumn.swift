import SwiftUI

struct TablesColumn: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        @Bindable var router = router
        let title = (router.place ?? .allTables).title
        let tables = router.shown(in: store)
        List(selection: $router.tableID) {
            Section {
                ForEach(tables) { table in
                    TableRow(table: table).tag(table.id)
                }
            } header: {
                ColumnHeader(title)
            }
        }
        .listStyle(.sidebar)
        .overlay { if tables.isEmpty { empty } }
        .columnTitle(title)
        .toolbar {
            if size != .regular { ToolbarItem(placement: .primaryAction) { NewTableButton() } }
        }
        .onChange(of: router.live(in: store), initial: true) { _, table in router.saw(table) }
    }

    @ViewBuilder
    private var empty: some View {
        if case let .failed(message) = store.phase {
            ContentUnavailableView {
                Label("Not Connected", systemImage: "wifi.slash")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { ConnectionKeeper.shared.restart(store) }
            }
        } else if !store.hasLoadedTables {
            ProgressView("Connecting")
        } else {
            ContentUnavailableView("No Open Tables", systemImage: "square.grid.2x2")
        }
    }
}

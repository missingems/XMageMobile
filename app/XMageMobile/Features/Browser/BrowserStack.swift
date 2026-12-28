import SwiftUI

struct BrowserStack: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router

    var body: some View {
        let columns = router.columns(seatedAt: store.waitingTable?.id)
        let path = Binding {
            Array(columns.dropFirst())
        } set: { pages in
            router.trim(to: pages.count + 1, seatedAt: store.waitingTable?.id)
        }
        NavigationStack(path: path) {
            BrowserColumnView(column: columns[0])
                .navigationDestination(for: BrowserColumn.self) { BrowserColumnView(column: $0) }
        }
    }
}

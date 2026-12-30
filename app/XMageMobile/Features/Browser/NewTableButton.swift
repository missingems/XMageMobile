import SwiftUI

struct NewTableButton: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router

    var body: some View {
        Button("New Table", systemImage: "plus") { router.sheet = .newTable }
            .disabled(store.phase != .lobby || store.isReconnecting || store.isSeating || store.waitingTable != nil)
    }
}

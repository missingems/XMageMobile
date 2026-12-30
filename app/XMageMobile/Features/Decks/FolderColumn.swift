import SwiftUI

struct FolderColumn: View {
    let name: String

    @Environment(BrowserRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        List(selection: $router.shelfDeckID) {
            Section {
                ForEach(DeckShelf.shared.all.filter { $0.folder == name }) { deck in
                    ColumnRow {
                        Text(deck.name).lineLimit(1).frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                    }
                    .tag(deck.id)
                }
            } header: {
                ColumnHeader(name)
            }
        }
        .listStyle(.sidebar)
        .columnTitle(name)
    }
}

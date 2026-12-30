import SwiftUI

struct FoldersColumn: View {
    @Environment(BrowserRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        let counts = Dictionary(grouping: DeckShelf.shared.all, by: \.folder).mapValues(\.count)
        List(selection: $router.folder) {
            Section {
                ForEach(DeckShelf.shared.folders, id: \.self) { name in
                    ColumnRow { Label(name, systemImage: "folder").lineLimit(1).badge(counts[name] ?? 0) }.tag(name)
                }
                Button("Import Deck", systemImage: "square.and.arrow.down") { router.sheet = .importDeck }
            } header: {
                ColumnHeader("Decks")
            }
        }
        .listStyle(.sidebar)
        .columnTitle("Decks")
    }
}

import SwiftUI

struct ChooseDeckColumn: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        let format = router.current(in: store)?.deckType ?? ""
        let isSeated = router.tableID == store.waitingTable?.id
        List(selection: $router.deckID) {
            Section {
                rows(DeckShelf.shared.own, format)
                Button("Import Deck", systemImage: "square.and.arrow.down") { router.sheet = .importDeck }
            } header: {
                ColumnHeader("Choose Deck")
            }
            Section("Sample Decks") {
                rows(DeckShelf.shared.samples(for: format), format)
            }
        }
        .listStyle(.sidebar)
        .disabled(isSeated || store.isSeating)
        .columnTitle("Choose Deck")
    }

    private func rows(_ decks: [DeckSummary], _ format: String) -> some View {
        ForEach(decks) { deck in
            let verdict = DeckChecker.shared.verdict(deck.id, in: format)
            DeckRow(deck: deck, format: format, verdict: verdict)
                .tag(deck.id)
                .selectionDisabled(verdict == nil || verdict?.problem != nil)
                .task(id: "\(format)/\(deck)") { await DeckChecker.shared.check(deck.id, in: format) }
        }
    }
}

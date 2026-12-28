import SwiftUI

struct TableKeys: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router

    var body: some View {
        Group {
            Button("Previous") { move(-1) }.keyboardShortcut(.upArrow, modifiers: [])
            Button("Next") { move(1) }.keyboardShortcut(.downArrow, modifiers: [])
            Button("Next Column", action: forward).keyboardShortcut(.rightArrow, modifiers: [])
            Button("Previous Column", action: back).keyboardShortcut(.leftArrow, modifiers: [])
        }
        .disabled(router.showsTableChat)
        .opacity(0)
        .accessibilityHidden(true)
    }

    private var isSeated: Bool { router.tableID != nil && router.tableID == store.waitingTable?.id }

    private var decks: [String] {
        guard let format = router.current(in: store)?.deckType else { return [] }
        return (DeckShelf.shared.own + DeckShelf.shared.samples(for: format)).map(\.id)
            .filter { DeckChecker.shared.isPlayable($0, in: format) }
    }

    private func move(_ step: Int) {
        if router.deckID != nil, !isSeated {
            router.deckID = Self.next(router.deckID, in: decks, step)
        } else {
            router.tableID = Self.next(router.tableID, in: router.shown(in: store).map(\.id), step)
        }
    }

    private func forward() {
        if router.tableID == nil { move(1) } else if router.deckID == nil, !isSeated { router.deckID = decks.first }
    }

    private func back() {
        if router.deckID != nil, !isSeated { router.deckID = nil } else { router.tableID = nil }
    }

    static func next(_ item: String?, in items: [String], _ step: Int) -> String? {
        guard let item, let index = items.firstIndex(of: item) else { return items.first }
        return items[min(max(index + step, 0), items.count - 1)]
    }
}

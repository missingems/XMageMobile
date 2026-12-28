import SwiftUI

struct BrowserAlerts: ViewModifier {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router

    func body(content: Content) -> some View {
        @Bindable var store = store
        content
            .alert("Something Went Wrong", isPresented: $store.showsLobbyAlert, presenting: store.lobbyAlert) { _ in
                Button("OK") {}
            } message: { text in
                Text(text)
            }
            .alert("Deck Not Accepted", isPresented: Binding(get: { !store.deckProblems.isEmpty }, set: { if !$0 { store.dismissDeckProblems() } }),
                   presenting: store.deckProblems) { _ in
                Button("OK") {}
            } message: { problems in
                Text(problems.prefix(6).map { [$0.line, $0.reason].filter { !$0.isEmpty }.joined(separator: "\n") }.joined(separator: "\n"))
            }
            .onChange(of: store.deckProblems) { _, problems in
                guard let first = problems.first, let deck = router.deckID, let table = router.current(in: store) else { return }
                DeckChecker.shared.reject(deck, in: table.deckType, reason: first.line.isEmpty ? first.reason : "\(first.line): \(first.reason)")
                router.deckID = nil
            }
    }
}

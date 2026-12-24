import SwiftUI

struct DeckProfileLoader: ViewModifier {
    let id: String
    @Binding var profile: DeckProfile?

    func body(content: Content) -> some View {
        content.task(id: id) {
            guard let list = DeckShelf.shared.list(id) else {
                profile = nil
                return
            }
            profile = DeckProfile(list: list, facts: [:])
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            let facts = await CardFactsStore.shared.facts(for: list.lines.map(\.frontName))
            guard !Task.isCancelled else { return }
            profile = DeckProfile(list: list, facts: facts)
        }
    }
}

extension View {
    func deckProfile(_ id: String, into profile: Binding<DeckProfile?>) -> some View {
        modifier(DeckProfileLoader(id: id, profile: profile))
    }
}

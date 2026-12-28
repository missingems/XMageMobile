import SwiftUI

struct DeckColumn: View {
    let id: String

    @Environment(BrowserRouter.self) private var router
    @State private var facts: [String: CardFacts] = [:]
    @State private var card: DeckCard?
    @State private var isRenaming = false
    @State private var isDeleting = false
    @State private var name = ""

    private var shelf: DeckShelf { .shared }

    var body: some View {
        let list = shelf.list(id)
        List {
            Section {
                LabeledContent("Cards", value: list?.count ?? 0, format: .number)
                if shelf.summary(id)?.isImported == true {
                    Button("Rename", systemImage: "pencil") {
                        name = shelf.title(id)
                        isRenaming = true
                    }
                    Button("Delete Deck", systemImage: "trash", role: .destructive) { isDeleting = true }.tint(.red)
                }
            } header: {
                ColumnHeader(shelf.title(id))
            }
            if let list {
                if list.needsCommander, shelf.summary(id)?.isImported == true { commanders(list) }
                ForEach(DeckGroup.groups(list, facts: facts)) { group in
                    Section("\(group.title) · \(group.count)") {
                        ForEach(group.lines) { line in
                            Button { card = line.deckCard } label: {
                                LabeledContent(line.name, value: line.count, format: .number)
                            }
                            .foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .columnTitle(shelf.title(id))
        .task(id: list) {
            guard let list else { return }
            facts = await CardFactsStore.shared.facts(for: list.lines.map(\.frontName))
        }
        .sheet(item: $card) { CardSheet(card: $0) }
        .alert("Rename Deck", isPresented: $isRenaming) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) {}
            Button("Save") { shelf.rename(id, to: name) }
        }
        .confirmationDialog("Delete “\(shelf.title(id))”?", isPresented: $isDeleting, titleVisibility: .visible) {
            Button("Delete Deck", role: .destructive) {
                router.shelfDeckID = nil
                shelf.delete(id)
            }
        }
    }

    private func commanders(_ list: DeckList) -> some View {
        Section("Choose Commander") {
            ForEach(list.main.filter { facts[$0.frontName]?.canLead == true }) { line in
                Button(line.name) {
                    var copy = list
                    copy.makeCommander(line.name)
                    shelf.save(copy, replacing: id)
                }
            }
        }
    }
}

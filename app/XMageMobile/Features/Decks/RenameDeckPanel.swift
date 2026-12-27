import SwiftUI

struct RenameDeckPanel: View {
    let id: String

    @Environment(ShellRouter.self) private var router
    @State private var name = ""

    var body: some View {
        TitledPanel(title: "Rename Deck", onClose: router.dismiss) {
            VStack(spacing: 12) {
                ParchmentField(prompt: "Deck name", text: $name, symbol: "pencil", onSubmit: save)
                Button("Save", action: save)
                    .buttonStyle(.game(.primary))
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .frame(maxWidth: 380)
        .onAppear { name = DeckShelf.shared.title(id) }
    }

    private func save() {
        DeckShelf.shared.rename(id, to: name)
        router.dismiss()
    }
}

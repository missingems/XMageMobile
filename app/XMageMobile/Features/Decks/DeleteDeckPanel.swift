import SwiftUI

struct DeleteDeckPanel: View {
    let id: String

    @Environment(ShellRouter.self) private var router
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck

    var body: some View {
        TitledPanel(title: "Throw Away?", onClose: router.dismiss) {
            VStack(spacing: 14) {
                Text("“\(DeckShelf.shared.title(id))” leaves your shelf for good.")
                    .font(.body(16, weight: .semibold))
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    Button("Keep It", action: router.dismiss)
                        .buttonStyle(.game(.secondary))
                    Button("Delete Deck") {
                        DeckShelf.shared.delete(id)
                        if deck == id { deck = PlayerProfile.defaultDeck }
                        router.dismiss()
                        router.back()
                    }
                    .buttonStyle(.game(.danger))
                }
            }
        }
        .frame(maxWidth: 400)
    }
}

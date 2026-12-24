import SwiftUI

struct PasswordPanel: View {
    let table: OnlineTable

    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck
    @State private var password = ""

    var body: some View {
        TitledPanel(title: "Locked Table", onClose: router.dismiss) {
            VStack(spacing: 12) {
                Text("“\(table.title)” needs the secret word.")
                    .font(.body(16, weight: .semibold))
                    .multilineTextAlignment(.center)
                ParchmentField(prompt: "Password", text: $password, isSecret: true, symbol: "key.fill", onSubmit: join)
                Button("Sit Down", action: join)
                    .buttonStyle(.game(.primary))
                    .disabled(password.isEmpty)
            }
        }
        .frame(maxWidth: 380)
    }

    private func join() {
        guard !password.isEmpty else { return }
        store.joinTable(table, deck: DeckShelf.shared.choice(deck), password: password)
        router.dismiss()
    }
}

import SwiftUI

struct PlayerSettings: View {
    @Environment(GameStore.self) private var store
    @AppStorage("username") private var username = PlayerProfile.defaultName
    @State private var name = ""

    var body: some View {
        Section {
            TextField("Name", text: $name)
                .autocorrectionDisabled()
                .onSubmit(save)
            if trimmed != username {
                Button("Save", action: save).disabled(!(3...14).contains(trimmed.count) || store.waitingTable != nil)
            }
        } header: {
            ColumnHeader("Player")
        } footer: {
            Text("Other players see this name. Use 3 to 14 characters.")
        }
        .onAppear { name = username }
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        guard (3...14).contains(trimmed.count), trimmed != username, store.waitingTable == nil else { return }
        username = trimmed
        name = trimmed
        ConnectionKeeper.shared.restart(store)
    }
}

import SwiftUI

struct WelcomeSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .onSubmit(save)
                } footer: {
                    Text("Other players see this name. Use 3 to 14 characters.")
                }
            }
            .navigationTitle("Your Name")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done", action: save).disabled(!isValid) }
            }
        }
        .interactiveDismissDisabled()
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isValid: Bool { (3...14).contains(trimmed.count) }

    private func save() {
        guard isValid else { return }
        UserDefaults.standard.set(trimmed, forKey: "username")
        dismiss()
        ConnectionKeeper.shared.restart(store)
    }
}

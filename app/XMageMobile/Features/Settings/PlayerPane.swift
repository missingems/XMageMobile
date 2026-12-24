import SwiftUI

struct PlayerPane: View {
    @Environment(GameStore.self) private var store
    @AppStorage("username") private var username = PlayerProfile.defaultName
    @AppStorage("portrait") private var portrait = -1
    @State private var name = ""

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(spacing: 8) {
                Medallion(emblem: Emblem.chosen(portrait, for: username), diameter: 100)
                ParchmentField(prompt: "Your name", text: $name, onSubmit: save)
                    .frame(width: 170)
                if name.trimmingCharacters(in: .whitespaces) != username, !name.isEmpty {
                    Button("Save Name", action: save)
                        .buttonStyle(.game(.primary, size: 15))
                } else {
                    Text("Others see this name.")
                        .font(.body(13))
                        .opacity(0.75)
                }
            }
            PortraitGrid(name: username, selection: $portrait, diameter: 46)
        }
        .onAppear { name = username }
        .onDisappear(perform: save)
    }

    private func save() {
        let trimmed = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(14))
        guard !trimmed.isEmpty, trimmed != username else { return }
        username = trimmed
        name = trimmed
        if store.phase == .lobby, store.waitingTable == nil {
            store.connect(PlayerProfile.serverSettings)
        }
    }
}

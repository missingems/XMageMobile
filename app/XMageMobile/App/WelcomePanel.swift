import SwiftUI

struct WelcomePanel: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @AppStorage("portrait") private var portrait = -1
    @State private var name = ""

    private var trimmed: String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(14))
    }

    var body: some View {
        TitledPanel(title: "Pull Up a Chair") {
            VStack(spacing: 10) {
                Text("What should the table call you?")
                    .font(.body(16, weight: .bold))
                HStack(spacing: 12) {
                    Medallion(emblem: Emblem.chosen(portrait, for: trimmed), diameter: 58)
                    ParchmentField(prompt: "Your name", text: $name, onSubmit: save)
                        .frame(maxWidth: 240)
                    Button("Sit Down", action: save)
                        .buttonStyle(.game(.primary, size: 19))
                        .disabled(trimmed.count < 3)
                }
                FittingScroll {
                    PortraitGrid(name: trimmed, selection: $portrait, diameter: 42)
                }
                Text(trimmed.count < 3 ? "At least three letters." : "Pick a portrait, or keep this one.")
                    .font(.body(13))
                    .opacity(0.75)
            }
        }
        .frame(maxWidth: 560)
    }

    private func save() {
        guard trimmed.count >= 3 else { return }
        UserDefaults.standard.set(trimmed, forKey: "username")
        router.dismiss()
        ConnectionKeeper.shared.restart(store)
    }
}

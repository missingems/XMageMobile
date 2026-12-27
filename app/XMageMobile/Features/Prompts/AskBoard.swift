import SwiftUI

struct AskBoard: View {
    let prompt: Prompt
    let onMinimise: () -> Void

    @Environment(GameStore.self) private var store

    var body: some View {
        TableModal(dimming: 0.45, onDismiss: onMinimise) {
            TitledPanel(title: "Well?", onClose: onMinimise, closeSymbol: "arrow.down.right.and.arrow.up.left",
                        closeLabel: "Look at the table") {
                VStack(spacing: 14) {
                    RuleText(prompt.message, size: 18)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 14) {
                        Button(prompt.noLabel ?? "No") { store.answer(false) }
                            .buttonStyle(.game(.secondary, size: 19))
                        Button(prompt.yesLabel ?? "Yes") { store.answer(true) }
                            .buttonStyle(.game(.primary, size: 19))
                    }
                }
            }
            .frame(maxWidth: 480)
        }
    }
}

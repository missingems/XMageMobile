import SwiftUI

struct PromptBoard: View {
    let prompt: Prompt
    let onMinimise: () -> Void

    @Environment(GameStore.self) private var store
    @State private var zoomed: Card?

    private var canSkip: Bool { prompt.required != true }

    var body: some View {
        TableModal(dimming: 0.55, onDismiss: minimise) {
            TitledPanel(title: title, onClose: minimise, closeSymbol: "arrow.down.right.and.arrow.up.left",
                        closeLabel: "Look at the table") {
                VStack(spacing: 10) {
                    if !prompt.message.isEmpty {
                        RuleText(prompt.message, size: 16)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .minimumScaleFactor(0.85)
                    }
                    content
                }
            }
            .frame(maxWidth: width)
        }
        .overlay {
            if let zoomed {
                TableCardZoom(card: zoomed) { self.zoomed = nil }
            }
        }
    }

    private func minimise() {
        SoundBox.shared.play(.panelClose)
        onMinimise()
    }

    private var width: CGFloat {
        switch prompt.kind {
        case .amount: 440
        case .multiAmount: 500
        case .choice, .ability: 560
        default: 700
        }
    }

    private var title: String {
        switch prompt.kind {
        case .ability: "Choose an Ability"
        case .amount: "How Much?"
        case .multiAmount: "Share It Out"
        case .pile: "Pick a Pile"
        case .target: "Choose a Card"
        default: "Make a Choice"
        }
    }

    @ViewBuilder
    private var content: some View {
        switch prompt.kind {
        case .choice, .ability:
            ChoiceBoard(choices: prompt.choices ?? [], isAbility: prompt.kind == .ability,
                        onSkip: canSkip ? { store.done() } : nil) { store.choose($0) }
        case .amount:
            AmountBoard(range: (prompt.min ?? 0)...max(prompt.min ?? 0, prompt.max ?? 0),
                        onSkip: canSkip ? { store.done() } : nil) { store.chooseAmount($0) }
        case .multiAmount:
            MultiAmountBoard(rows: prompt.rows ?? [], total: (prompt.min ?? 0)...max(prompt.min ?? 0, prompt.max ?? Int.max)) {
                store.chooseAmounts($0)
            }
        case .pile:
            PileBoard(pile1: prompt.pile1 ?? [], pile2: prompt.pile2 ?? [], onZoom: { zoomed = $0 }) { store.choosePile($0) }
        case .target:
            TargetBoard(cards: prompt.cards ?? [], doneLabel: canSkip ? prompt.doneLabel ?? "Done" : nil,
                        onDone: { store.done() }, onZoom: { zoomed = $0 }) { store.activate($0) }
        default:
            Button("Done") { store.done() }
                .buttonStyle(.game(.primary))
        }
    }
}

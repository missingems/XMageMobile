import SwiftUI

struct PileBoard: View {
    let pile1: [Card]
    let pile2: [Card]
    let onZoom: (Card) -> Void
    let onChoose: (Bool) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            pile("Pile 1", cards: pile1) { onChoose(true) }
            pile("Pile 2", cards: pile2) { onChoose(false) }
        }
    }

    private func pile(_ title: String, cards: [Card], action: @escaping () -> Void) -> some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal) {
                HStack(spacing: -28) {
                    ForEach(cards) { card in
                        PromptCard(card: card, width: 112, onTap: { onZoom(card) }, onZoom: { onZoom(card) })
                    }
                }
                .padding(10)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.center, for: .alignment)
            Button("Take \(title) · \(cards.count)", action: action)
                .buttonStyle(.game(.primary, size: 17))
        }
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(Theme.ink.opacity(0.45), in: .rect(cornerRadius: 16))
    }
}

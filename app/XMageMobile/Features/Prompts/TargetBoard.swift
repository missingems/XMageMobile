import SwiftUI

struct TargetBoard: View {
    let cards: [Card]
    var doneLabel: String?
    let onDone: () -> Void
    let onZoom: (Card) -> Void
    let onChoose: (Card) -> Void

    private var ordered: [Card] {
        cards.filter(\.choosable) + cards.filter { !$0.choosable }
    }

    var body: some View {
        VStack(spacing: 8) {
            if cards.count > 9 {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 12)], spacing: 12) {
                        ForEach(ordered) { card($0, width: 100) }
                    }
                    .padding(8)
                }
                .frame(maxHeight: 250)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        ForEach(ordered) { card($0, width: 140) }
                    }
                    .padding(10)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .defaultScrollAnchor(.center, for: .alignment)
            }
            HStack(spacing: 14) {
                Text("Tap to choose, hold to read.")
                    .font(.body(13, weight: .semibold))
                    .opacity(0.75)
                if let doneLabel {
                    Button(doneLabel, action: onDone)
                        .buttonStyle(.game(.secondary, size: 16))
                }
            }
        }
    }

    private func card(_ card: Card, width: Double) -> some View {
        PromptCard(card: card, width: width, isDimmed: !card.choosable,
                   glow: card.selected ? Theme.mint : card.choosable ? Theme.azure : nil) {
            if card.choosable { onChoose(card) } else { onZoom(card) }
        } onZoom: {
            onZoom(card)
        }
    }
}

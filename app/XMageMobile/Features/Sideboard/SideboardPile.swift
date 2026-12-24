import SwiftUI

struct SideboardPile: View {
    let title: String
    let cards: [DeckCard]
    var emptyText = ""
    let onMove: (DeckCard) -> Void
    let onZoom: (DeckCard) -> Void

    var body: some View {
        VStack(spacing: 6) {
            Text("\(title) · \(cards.reduce(0) { $0 + $1.count })")
                .font(.display(17))
                .foregroundStyle(Theme.brassLight)
            ScrollView {
                if cards.isEmpty {
                    Text(emptyText)
                        .font(.body(14, weight: .semibold))
                        .opacity(0.7)
                        .multilineTextAlignment(.center)
                        .padding(.top, 30)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 8)], spacing: 10) {
                    ForEach(cards) { card in
                        Button {
                            onMove(card)
                        } label: {
                            DeckCardImage(card: card, width: 68)
                                .shadow(color: .black.opacity(0.55), radius: 4, y: 3)
                                .overlay(alignment: .bottomTrailing) {
                                    Text("×\(card.count)")
                                        .font(.display(14))
                                        .foregroundStyle(Theme.walnutDark)
                                        .padding(.horizontal, 6)
                                        .background(Theme.brassLight, in: .capsule)
                                        .offset(x: 3, y: 3)
                                }
                        }
                        .buttonStyle(.press)
                        .highPriorityGesture(LongPressGesture(minimumDuration: 0.35).onEnded { _ in onZoom(card) })
                        .accessibilityLabel("\(card.count) \(card.name)")
                        .accessibilityHint("Moves one copy")
                        .accessibilityAction(named: "Look closer") { onZoom(card) }
                    }
                }
                .padding(8)
            }
        }
        .padding(.top, 8)
        .background(Theme.ink.opacity(0.5), in: .rect(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.brassDark, lineWidth: 1.5) }
        .foregroundStyle(Theme.parchment)
    }
}

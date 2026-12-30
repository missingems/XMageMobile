import SwiftUI

struct SideboardPile: View {
    let title: String
    let cards: [DeckCard]
    let unit: CGFloat
    var emptyText = ""
    let onMove: (DeckCard) -> Void
    let onZoom: (DeckCard) -> Void

    var body: some View {
        let width = max(74 * unit, 54)
        VStack(alignment: .leading, spacing: 10 * unit) {
            HStack(alignment: .firstTextBaseline, spacing: 8 * unit) {
                Text(title).font(PortalStyle.font(max(20 * unit, 15)))
                Text("\(cards.reduce(0) { $0 + $1.count })")
                    .font(PortalStyle.font(max(20 * unit, 15), strong: false))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .opacity(0.6)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ScrollView {
                if cards.isEmpty {
                    Text(emptyText)
                        .font(.system(size: max(15 * unit, 13)))
                        .opacity(0.6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: width, maximum: width), spacing: 10 * unit)], alignment: .leading, spacing: 12 * unit) {
                    ForEach(cards) { card in
                        Button {
                            onMove(card)
                        } label: {
                            DeckCardImage(card: card, width: width)
                                .overlay(alignment: .bottomTrailing) {
                                    if card.count > 1 {
                                        PortalCapsule(text: "×\(card.count)", size: max(14 * unit, 12))
                                            .padding(3 * unit)
                                    }
                                }
                        }
                        .buttonStyle(PortalPress())
                        .highPriorityGesture(LongPressGesture(minimumDuration: 0.35).onEnded { _ in onZoom(card) })
                        .accessibilityLabel("\(card.count) \(card.name)")
                        .accessibilityHint("Moves one copy")
                        .accessibilityAction(named: "Look closer") { onZoom(card) }
                    }
                }
                .padding(.bottom, 12 * unit)
            }
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(.white)
    }
}

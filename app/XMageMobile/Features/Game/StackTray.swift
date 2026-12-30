import SwiftUI

struct StackTray: View {
    let cards: [Card]
    let unit: CGFloat
    let onInspect: (Card) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Stack · \(cards.count)")
                .font(.display(11 * unit))
                .foregroundStyle(Theme.gold)
            ForEach(Array(cards.prefix(4).enumerated()), id: \.element.id) { index, card in
                Button {
                    onInspect(card)
                } label: {
                    Text("\(index + 1). \(card.name)")
                        .font(.body(10.5 * unit, weight: index == 0 ? .heavy : .medium))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityHint(index == 0 ? "Resolves first" : "")
            }
        }
        .foregroundStyle(Theme.paper)
        .padding(.horizontal, 9 * unit)
        .padding(.vertical, 6 * unit)
        .frame(width: 128 * unit)
        .background { HUDPlate(fill: Theme.night, radius: 12 * unit) }
    }
}

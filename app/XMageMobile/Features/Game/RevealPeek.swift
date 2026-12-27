import SwiftUI

struct RevealPeek: View {
    let group: RevealedGroup
    let unit: CGFloat
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 8 * unit) {
                HStack(spacing: -34 * unit) {
                    ForEach(group.cards.prefix(4)) { card in
                        CardArt(card: card, width: 52 * unit)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(group.cards.count == 1 ? group.cards[0].name : "\(group.cards.count) cards")
                        .font(.display(13 * unit))
                        .lineLimit(2)
                    Text(group.heading)
                        .font(.system(size: 11 * unit, weight: .semibold, design: .rounded))
                        .opacity(0.8)
                        .lineLimit(2)
                }
                .foregroundStyle(Theme.parchment)
                .frame(maxWidth: 120 * unit, alignment: .leading)
            }
            .padding(8 * unit)
            .background { HUDPlate(fill: Theme.night, radius: 14 * unit, edge: Theme.brass) }
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel("\(group.heading): \(group.cards.map(\.name).formatted())")
        .accessibilityHint("Shows the cards")
    }
}

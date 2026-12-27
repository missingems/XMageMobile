import SwiftUI

struct TableCardZoom: View {
    let card: Card
    let onClose: () -> Void

    var body: some View {
        TableModal(dimming: 0.75, onDismiss: onClose) {
            GeometryReader { proxy in
                HStack(spacing: 18) {
                    CardArt(card: card, width: min(330, (proxy.size.height - 8) * 0.716))
                        .shadow(color: .black.opacity(0.7), radius: 20, y: 12)
                        .onTapGesture(perform: onClose)
                    if !card.rules.isEmpty {
                        FittingScroll {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(card.name).font(.display(20))
                                ForEach(Array(card.rules.enumerated()), id: \.offset) { _, rule in
                                    RuleText(rule, size: 15, subject: card.name)
                                }
                            }
                            .padding(16)
                        }
                        .frame(maxWidth: 260)
                        .background { PanelSurface(surface: .parchment) }
                        .foregroundStyle(Theme.ink)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
    }
}

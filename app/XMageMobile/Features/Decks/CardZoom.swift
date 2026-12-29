import SwiftUI

struct CardZoom: View {
    let card: DeckCard
    let onClose: () -> Void

    var body: some View {
        TableModal(dimming: 0.75, onDismiss: onClose) {
            GeometryReader { proxy in
                HStack(spacing: 28) {
                    DeckCardImage(card: card, width: min(330, (proxy.size.height - 8) / 1.396))
                        .shadow(color: .black.opacity(0.7), radius: 20, y: 12)
                        .onTapGesture(perform: onClose)
                    Button("Close", action: onClose)
                        .buttonStyle(PortalPill(tone: .dark, height: 46, width: 120))
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
    }
}

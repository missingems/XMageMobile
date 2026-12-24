import SwiftUI

struct CardZoom: View {
    let card: DeckCard
    var actionTitle: String?
    var action: () -> Void = {}
    let onClose: () -> Void

    var body: some View {
        TableModal(dimming: 0.75, onDismiss: onClose) {
            GeometryReader { proxy in
                HStack(spacing: 18) {
                    DeckCardImage(card: card, width: min(330, (proxy.size.height - 8) / 1.396))
                        .shadow(color: .black.opacity(0.7), radius: 20, y: 12)
                        .onTapGesture(perform: onClose)
                    VStack(spacing: 12) {
                        if let actionTitle {
                            Button(actionTitle) {
                                action()
                                onClose()
                            }
                            .buttonStyle(.game(.primary))
                        }
                        Button("Put Back", action: onClose)
                            .buttonStyle(.game(.secondary, size: 17))
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
    }
}

import SwiftUI

struct PromptCard: View {
    let card: Card
    var width: Double = 130
    var isDimmed = false
    var glow: Color?
    let onTap: () -> Void
    let onZoom: () -> Void

    var body: some View {
        Button(action: onTap) {
            CardArt(card: card, width: width)
                .saturation(isDimmed ? 0.3 : 1)
                .brightness(isDimmed ? -0.18 : 0)
                .overlay {
                    if let glow {
                        RoundedRectangle(cornerRadius: width * 0.05)
                            .strokeBorder(glow, lineWidth: 3)
                            .shadow(color: glow, radius: 9)
                    }
                }
                .shadow(color: .black.opacity(0.6), radius: 8, y: 6)
        }
        .buttonStyle(.press)
        .highPriorityGesture(LongPressGesture(minimumDuration: 0.35).onEnded { _ in
            Haptics.tick()
            onZoom()
        })
        .accessibilityLabel(card.name)
        .accessibilityAction(named: "Look closer", onZoom)
    }
}

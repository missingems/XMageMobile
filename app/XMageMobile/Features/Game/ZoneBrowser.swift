import SwiftUI

struct ZoneBrowser: View {
    let request: ZoneRequest
    let height: CGFloat
    let canAct: (Card) -> Bool
    let onPick: (Card) -> Void
    let onInspect: (Card) -> Void
    let onClose: () -> Void

    var body: some View {
        let cardWidth = min(150, height * 0.3)
        GamePanel {
            VStack(spacing: 10) {
                HStack {
                    Text("\(request.title) · \(request.cards.count)")
                        .font(.display(19))
                    Spacer()
                    Button("Close", action: onClose)
                        .buttonStyle(.game(.secondary, size: 13))
                }
                if request.cards.isEmpty {
                    Text("Nothing here yet.")
                        .font(.system(.body, design: .rounded))
                        .frame(height: cardWidth / CardFrameStyle.aspectRatio)
                } else {
                    ScrollView(.horizontal) {
                        LazyHStack(spacing: 10) {
                            ForEach(ordered) { card in
                                Button {
                                    canAct(card) ? onPick(card) : onInspect(card)
                                } label: {
                                    CardArt(card: card, width: cardWidth)
                                        .overlay {
                                            if canAct(card) {
                                                RoundedRectangle(cornerRadius: CardFrameStyle.cornerRadius(forWidth: cardWidth))
                                                    .strokeBorder(Theme.mint, lineWidth: 4)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Details", systemImage: "info.circle") { onInspect(card) }
                                }
                                .accessibilityLabel(card.name)
                            }
                        }
                        .padding(4)
                    }
                    .frame(height: cardWidth / CardFrameStyle.aspectRatio + 8)
                }
            }
        }
        .padding(.horizontal, 24)
    }

    private var ordered: [Card] {
        request.cards.filter(canAct) + request.cards.filter { !canAct($0) }
    }
}

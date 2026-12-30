import SwiftUI

struct PortalPileView: View, Equatable {
    let item: PortalPileItem
    let touch: PortalTouch

    static func == (a: PortalPileView, b: PortalPileView) -> Bool {
        a.item == b.item && a.touch === b.touch
    }

    var body: some View {
        let width = item.width
        Group {
            if item.kind == .library {
                deck(width)
            } else if let art = item.art {
                PortalCardImage(art: art, width: width)
                    .portalShadow(radius: width * 0.05, shadow: width * 0.04, y: width * 0.025)
                    .portalOutline(item.outline?.color, radius: width * 0.055)
                    .scaleEffect(y: 1.12)
                    .rotationEffect(.degrees(item.kind == .exile ? -90 : 0))
            }
        }
        .contentShape(.rect)
        .portalGestures(.pile(item.kind, item.playerId), touch: touch)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.label)
        .position(item.centre)
    }

    private func deck(_ width: CGFloat) -> some View {
        let back = PortalArt(faceDownCard)
        let layers = min(6, max(item.count, 0))
        let top = CGFloat(max(layers - 1, 0))
        return ZStack {
            ForEach(0..<layers, id: \.self) { i in
                PortalCardImage(art: back, width: width)
                    .brightness(i == 5 ? 0.04 : -0.05 + Double(i % 2) * 0.05)
                    .portalShadow(radius: width * 0.05, shadow: i == 0 ? 3 : 0, y: 2)
                    .scaleEffect(y: 1.12)
                    .offset(x: item.rise.width * CGFloat(i), y: item.rise.height * CGFloat(i))
            }
        }
        .frame(width: width, height: width * PortalStyle.cardRatio)
        .overlay(alignment: .bottomTrailing) {
            PortalCapsule(text: "\(item.count)", size: max(width * 0.3, 11))
                .padding(.trailing, width * 0.05)
                .padding(.bottom, width * 0.03)
                .scaleEffect(y: 1.12)
                .offset(x: item.rise.width * top, y: item.rise.height * top)
        }
    }

    private var faceDownCard: Card {
        var card = Card(id: "", name: "")
        card.faceDown = true
        return card
    }
}

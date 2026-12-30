import SwiftUI

struct PortalPieceView: View, Equatable {
    let item: PortalPieceItem
    let raised: Bool
    let touch: PortalTouch

    static func == (a: PortalPieceView, b: PortalPieceView) -> Bool {
        a.item == b.item && a.raised == b.raised && a.touch === b.touch
    }

    var body: some View {
        let width = item.width
        let height = width * PortalStyle.cardRatio
        let radius = width * 0.05
        let foot = max(width * 0.115, 10)
        ZStack {
            ForEach(Array(item.attachments.enumerated().reversed()), id: \.element.id) { index, attachment in
                let step = CGFloat(index + 1)
                PortalCardImage(art: attachment.art, width: width * 0.86)
                    .portalShadow(radius: radius, shadow: 3, y: 2)
                    .portalOutline(attachment.outline?.color, radius: radius)
                    .portalGestures(.piece(attachment.id), touch: touch)
                    .accessibilityElement()
                    .accessibilityLabel("Attached, \(attachment.art.name)")
                    .offset(x: width * 0.17 * step, y: -height * 0.13 * step)
            }
            PortalCardImage(art: item.art, width: width, showsArtist: true)
                .overlay(alignment: .bottomTrailing) {
                    VStack(alignment: .trailing, spacing: width * 0.025) {
                        if let stat = item.stat {
                            PortalCapsule(text: stat.text, size: max(width * 0.16, 14), label: stat.label)
                        }
                        if !item.tokens.isEmpty {
                            HStack(spacing: width * 0.02) {
                                ForEach(item.tokens) { token in
                                    PortalTokenView(token: token, size: max(width * 0.18, 13))
                                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                                }
                            }
                        }
                    }
                    .fixedSize()
                    .padding(.trailing, width * 0.05)
                    .padding(.bottom, foot + width * 0.03)
                }
                .overlay(alignment: .topLeading) {
                    if item.count > 1 {
                        PortalCapsule(text: "×\(item.count)", size: max(width * 0.14, 12))
                            .offset(x: -width * 0.06, y: -width * 0.05)
                    }
                }
                .overlay {
                    if item.tapped {
                        RoundedRectangle(cornerRadius: radius, style: .continuous).fill(.black.opacity(0.45))
                    }
                }
                .portalOutline(item.outline?.color, radius: width * 0.055)
                .portalShadow(radius: radius, shadow: raised ? 12 : 4, y: raised ? 12 : 3)
                .contentShape(.rect)
                .portalGestures(.piece(item.id), touch: touch)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(item.label)
        }
        .scaleEffect(y: 1.12)
        .rotationEffect(.degrees(item.tapped ? 7 : 0))
        .scaleEffect(raised || item.forward ? 1.05 : 1)
    }
}

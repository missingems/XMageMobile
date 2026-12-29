import SwiftUI

struct PortalTheirHand: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let total = model.them?.handCount ?? 0
        let count = min(total, 9)
        let step = min(53, 320 / CGFloat(max(count, 1)))
        var card = Card(id: "", name: "")
        card.faceDown = true
        let back = PortalArt(card)
        return ZStack {
            ForEach(0..<count, id: \.self) { i in
                let d = CGFloat(i) - CGFloat(count - 1) / 2
                PortalCardImage(art: back, width: 56 * frame.k)
                    .rotationEffect(.degrees(180 - Double(d) * 4))
                    .position(x: frame.w / 2 + d * step * frame.k, y: (-6 - d * d * 1.5) * frame.k)
            }
            if total > count {
                PortalCapsule(text: "\(total)", size: 15 * frame.k)
                    .position(x: frame.w / 2 + CGFloat(count) / 2 * step * frame.k + 26 * frame.k, y: 22 * frame.k)
            }
        }
        .onTapGesture {
            if let id = model.them?.id { touch.openRevealedHand(of: id) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Their hand, \(total) cards")
    }
}

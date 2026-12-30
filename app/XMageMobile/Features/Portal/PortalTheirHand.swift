import SwiftUI

struct PortalTheirHand: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let total = model.them?.handCount ?? 0
        let count = min(total, 9)
        let step = min(88, 500 / CGFloat(max(count, 1)))
        var card = Card(id: "", name: "")
        card.faceDown = true
        let back = PortalArt(card)
        return ZStack {
            ForEach(0..<count, id: \.self) { i in
                let d = CGFloat(i) - CGFloat(count - 1) / 2
                PortalCardImage(art: back, width: 94 * frame.k)
                    .scaleEffect(y: 1.12)
                    .rotationEffect(.degrees(180 - Double(d) * 3))
                    .position(frame.seat(d * step, 728 + d * d * 2))
            }
            if total > count {
                PortalCapsule(text: "\(total)", size: 25 * frame.k)
                    .position(frame.seat(CGFloat(count) / 2 * step + 44, 672))
            }
        }
        .onTapGesture {
            if let id = model.them?.id { touch.openRevealedHand(of: id) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Their hand, \(total) cards")
    }
}

import SwiftUI

struct PortalHandCard: View {
    let item: PortalHandItem
    let index: Int
    let count: Int
    let drop: CGFloat
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let width = PortalHandMetrics.width(frame)
        let d = CGFloat(index) - CGFloat(count - 1) / 2
        let dragged = model.drag.held == .hand(item.id)
        let raised = model.raised == item.id
        let ok = item.outline != nil
        let rest = CGPoint(x: frame.w / 2 + d * PortalHandMetrics.gap(count: count, frame: frame),
                           y: frame.h + drop + d * d * 2.4 * frame.k - (ok ? 6 * frame.k : 0))
        let lifted = CGPoint(x: rest.x, y: frame.h - width * PortalStyle.cardRatio * 1.15 / 2)
        PortalCardImage(art: item.art, width: width)
            .portalShadow(radius: width * 0.05, shadow: width * 0.04, y: width * 0.025)
            .portalOutline(item.outline?.color, radius: width * 0.055, line: 2)
            .contentShape(.rect)
            .rotationEffect(.degrees(dragged || raised ? 0 : Double(d) * 3))
            .scaleEffect(dragged ? 0.85 : raised ? 1.15 : 1)
            .portalGestures(.hand(item.id), touch: touch)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.label)
            .position(dragged ? model.drag.point : raised ? lifted : rest)
            .zIndex(dragged ? 10 : raised ? 9 : 0)
    }
}

import SwiftUI

struct PortalLandView: View, Equatable {
    let item: PortalLandItem
    let k: CGFloat
    let touch: PortalTouch

    static func == (a: PortalLandView, b: PortalLandView) -> Bool {
        a.item == b.item && a.k == b.k && a.touch === b.touch
    }

    var body: some View {
        let width = item.width
        let scale = width / (102 * k)
        let shown = min(item.total, 3)
        ZStack {
            ForEach(0..<shown, id: \.self) { n in
                PortalLandTile(art: item.art, width: width)
                    .offset(x: CGFloat(n - shown + 1) * 5 * k * scale, y: CGFloat(n - shown + 1) * 3 * k * scale)
            }
            PortalManaOrbs(kinds: item.mana, size: (item.mana.count > 1 ? 42 : 46) * k * scale * (item.mana.count > 2 ? 0.8 : 1))
                .scaleEffect(y: 1 / 1.12)
        }
        .brightness(item.ready == 0 ? -0.3 : 0)
        .saturation(item.ready == 0 ? 0.3 : 1)
        .portalOutline(item.outline?.color, radius: width * 0.09)
        .overlay(alignment: .bottomTrailing) {
            if item.total > 1 {
                PortalCapsule(text: item.ready == item.total ? "\(item.total)" : "\(item.ready) of \(item.total)",
                              size: max((item.ready == item.total ? 25 : 20) * k * scale, 12))
                    .offset(x: 9 * k, y: 7 * k)
            }
        }
        .contentShape(.rect)
        .portalGestures(.land(item.id), touch: touch)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.name), \(item.ready) of \(item.total) untapped")
        .scaleEffect(y: 1.12)
        .position(item.centre)
    }
}

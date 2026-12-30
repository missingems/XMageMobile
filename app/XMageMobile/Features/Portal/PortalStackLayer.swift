import SwiftUI

struct PortalStackLayer: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let width = 146 * frame.k
        ZStack {
            ForEach(model.stack) { item in
                let back = CGFloat(min(item.depth, 5))
                Group {
                    if let ability = item.ability {
                        PortalAbilityCard(art: item.art, ability: ability, mine: item.mine, width: width)
                    } else {
                        PortalCardImage(art: item.art, width: width)
                    }
                }
                    .portalShadow(radius: width * 0.05, shadow: width * 0.04, y: width * 0.025)
                    .portalOutline(item.outline?.color, radius: width * 0.055, line: 3)
                    .contentShape(.rect)
                    .portalGestures(.stack(item.id), touch: touch)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(item.label)
                    .scaleEffect(1 - back * 0.1)
                    .position(x: frame.w / 2 + (PortalLayout.stackCentre.x - back * 16) * frame.k,
                              y: (PortalLayout.stackCentre.y - back * 40) * frame.k)
                    .zIndex(Double(-item.depth))
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
    }
}

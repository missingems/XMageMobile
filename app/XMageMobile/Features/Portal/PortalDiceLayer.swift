import SwiftUI

struct PortalDiceLayer: View {
    let model: PortalModel

    var body: some View {
        let frame = model.frame
        let k = frame.k
        ZStack {
            if let them = model.them {
                PortalDie(text: "\(them.life)", tone: .theirs, reach: 41 * k)
                    .equatable()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Their life \(them.life)")
                    .position(x: frame.w / 2 - 247 * k, y: frame.h / 2 - 286 * k)
            }
            if let me = model.me {
                PortalDie(text: "\(me.life)", tone: .mine, reach: 53 * k)
                    .equatable()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Your life \(me.life)")
                    .position(x: frame.w / 2 - 312 * k, y: frame.h / 2 + 272 * k)
            }
        }
        .allowsHitTesting(false)
    }
}

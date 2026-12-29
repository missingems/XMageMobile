import SwiftUI

struct PortalGlobesLayer: View {
    let model: PortalModel

    var body: some View {
        let frame = model.frame
        let k = frame.k
        ZStack {
            if let them = model.them {
                PortalGlobe(art: "bloodthem", life: them.life, level: them.level,
                            ball: PortalBall(CGSize(width: 80 * k, height: 80 * k), 0.122, 0.036, 0.802, 0.635))
                    .equatable()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Their life \(them.life)")
                    .position(x: frame.w / 2 - 253.5 * k, y: frame.h / 2 - 278.5 * k)
            }
            if let me = model.me {
                PortalGlobe(art: "bloodme", life: me.life, level: me.level,
                            ball: PortalBall(CGSize(width: 96 * k, height: 96 * k), 0.074, 0.093, 0.824, 0.831))
                    .equatable()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Your life \(me.life)")
                    .position(x: frame.w / 2 - 323.5 * k, y: frame.h / 2 + 289.5 * k)
            }
        }
        .allowsHitTesting(false)
    }
}

import SwiftUI

struct PortalCoinsLayer: View {
    let model: PortalModel

    var body: some View {
        let frame = model.frame
        ZStack {
            if let them = model.them {
                PortalCoin(seat: them, active: them.isActive || model.isThinking, size: 98 * frame.k)
                    .equatable()
                    .position(frame.seat(PortalLayout.theirCoin.x, PortalLayout.theirCoin.up))
            }
            if let me = model.me {
                PortalCoin(seat: me, active: me.isActive && !model.isThinking, size: 81 * frame.k)
                    .equatable()
                    .position(frame.seat(PortalLayout.myCoin.x, PortalLayout.myCoin.up))
            }
            PortalClocks(model: model)
        }
        .allowsHitTesting(false)
    }
}

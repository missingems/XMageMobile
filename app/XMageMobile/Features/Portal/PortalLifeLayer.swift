import SwiftUI

struct PortalLifeLayer: View {
    let model: PortalModel

    var body: some View {
        ZStack {
            if let them = model.them {
                PortalLifePlate(life: them.life, isMine: false, seat: PortalLayout.theirPlate, size: CGSize(width: 90, height: 62), frame: model.frame)
            }
            if let me = model.me {
                PortalLifePlate(life: me.life, isMine: true, seat: PortalLayout.myPlate, size: CGSize(width: 68, height: 42), frame: model.frame)
            }
        }
        .allowsHitTesting(false)
    }
}

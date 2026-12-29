import SwiftUI

struct PortalClocks: View {
    let model: PortalModel

    var body: some View {
        let frame = model.frame
        ZStack {
            if let clock = model.them?.clock, model.me?.clock != nil {
                PortalClockText(clock: clock, size: max(24 * frame.k, 17))
                    .position(spot(-190, -287, in: frame))
            }
            if let clock = model.me?.clock, model.them?.clock != nil {
                PortalClockText(clock: clock, size: max(24 * frame.k, 17))
                    .position(spot(-192, 270, in: frame))
            }
        }
    }

    private func spot(_ x: CGFloat, _ y: CGFloat, in frame: PortalFrame) -> CGPoint {
        frame.unsee(CGPoint(x: frame.w / 2 + x * frame.k, y: frame.h / 2 + y * frame.k))
    }
}

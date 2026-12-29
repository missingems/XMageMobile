import SwiftUI

struct PortalClocks: View {
    let model: PortalModel

    var body: some View {
        let frame = model.frame
        ZStack {
            if let clock = model.them?.clock, model.me?.clock != nil {
                face(clock, at: PortalLayout.theirClock, size: 31, in: frame)
            }
            if let clock = model.me?.clock, model.them?.clock != nil {
                face(clock, at: PortalLayout.myClock, size: 25, in: frame)
            }
        }
    }

    private func face(_ clock: GameClock, at spot: (x: CGFloat, up: CGFloat), size: CGFloat, in frame: PortalFrame) -> some View {
        PortalClockText(clock: clock, size: size * frame.k)
            .position(frame.seat(spot.x, spot.up))
    }
}

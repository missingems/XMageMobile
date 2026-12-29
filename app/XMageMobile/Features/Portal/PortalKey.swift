import SwiftUI

struct PortalKey: ButtonStyle {
    let title: String
    let isMine: Bool
    let isThinking: Bool
    let opensList: Bool
    let frame: PortalFrame

    static let picture = CGRect(x: 1873, y: 595, width: 412, height: 195)

    func makeBody(configuration: Configuration) -> some View {
        let k = frame.k
        let seat = frame.seat(PortalLayout.orb.x, PortalLayout.orb.up)
        let size = CGSize(width: 112 * k, height: 40 * k)
        let isDown = configuration.isPressed
        ZStack {
            PortalPictures.table("\(isDown ? "down" : "key")-\(isMine ? "mine" : "theirs")")
                .resizable()
                .frame(width: Self.picture.width / 2.4 * k, height: Self.picture.height / 2.4 * k)
                .offset(x: frame.w / 2 + (Self.picture.midX - 1212) / 2.4 * k - frame.see(seat).x,
                        y: frame.h / 2 + (Self.picture.midY - 840) / 2.4 * k - frame.see(seat).y)
                .animation(.easeInOut(duration: 0.3), value: isMine)
            PortalLegend(title: title, isMine: isMine, size: max(17 * k, 13), isPulsing: isThinking, opensList: opensList)
                .frame(width: size.width, height: size.height)
                .projectionEffect(frame.plane(at: seat, size: size, z: isDown ? 7 : 13))
        }
        .frame(width: 150 * k, height: max(64 * k, 48))
        .contentShape(.rect)
    }
}

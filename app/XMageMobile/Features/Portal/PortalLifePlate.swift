import SwiftUI

struct PortalLifePlate: View {
    let life: Int
    let isMine: Bool
    let seat: (x: CGFloat, up: CGFloat)
    let size: CGSize
    let frame: PortalFrame

    var body: some View {
        let k = frame.k
        let seat = frame.seat(seat.x, seat.up)
        let at = frame.see(seat)
        let box = CGSize(width: size.width * k, height: size.height * k)
        Text(verbatim: "\(life)")
            .font(PortalStyle.font(box.height * 0.86))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.3)
            .contentTransition(.numericText(value: Double(life)))
            .foregroundStyle(isMine ? Color(red: 0.86, green: 0.95, blue: 1) : Color(red: 1, green: 0.90, blue: 0.87))
            .shadow(color: (isMine ? PortalStyle.accent : PortalStyle.danger).opacity(0.9), radius: box.height * 0.16)
            .frame(width: box.width, height: box.height)
            .animation(.snappy(duration: 0.35), value: life)
            .projectionEffect(frame.plane(at: seat, size: box, z: 4))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(isMine ? "Your" : "Their") life \(life)")
            .position(at)
    }
}

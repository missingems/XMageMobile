import SwiftUI

struct PortalGoKey: ButtonStyle {
    let tone: PortalPill.Tone
    let seat: CGPoint
    let frame: PortalFrame
    var scale: CGFloat = 1

    func makeBody(configuration: Configuration) -> some View {
        let unit = frame.k * scale
        let box = CGSize(width: 176 * unit, height: 107 * unit)
        let cap = CGSize(width: 118 * unit, height: 50 * unit)
        let isDown = configuration.isPressed
        ZStack {
            PortalPictures.table("\(isDown ? "pressed" : "go")-\(lamp)")
                .resizable()
                .frame(width: box.width, height: box.height)
                .projectionEffect(frame.plane(at: seat, size: box, z: 4))
            configuration.label
                .font(PortalStyle.font(29 * unit))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 1.5 * unit, y: unit)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: cap.width, height: cap.height)
                .projectionEffect(frame.plane(at: seat, size: cap, z: isDown ? 1 : 5))
        }
        .frame(width: 132 * unit, height: max(62 * unit, 44))
        .contentShape(.rect)
    }

    private var lamp: String {
        switch tone {
        case .blue: "blue"
        case .amber: "amber"
        case .dark, .red: "off"
        }
    }
}

import SwiftUI

struct PortalGoKey: ButtonStyle {
    let tone: PortalPill.Tone
    var place = 0
    let frame: PortalFrame

    static let ups = [PortalLayout.action.up] + PortalLayout.sides
    static let pictures = [
        CGRect(x: 1925, y: 672, width: 342, height: 156),
        CGRect(x: 1989, y: 803, width: 292, height: 140),
        CGRect(x: 2020, y: 911, width: 303, height: 149),
        CGRect(x: 2054, y: 1028, width: 315, height: 159),
    ]

    static func seat(_ place: Int, in frame: PortalFrame) -> CGPoint {
        frame.seat(PortalLayout.action.x, ups[min(place, ups.count - 1)])
    }

    func makeBody(configuration: Configuration) -> some View {
        let k = frame.k
        let spot = min(place, Self.pictures.count - 1)
        let unit = k * (spot == 0 ? 1 : 0.8)
        let seat = Self.seat(spot, in: frame)
        let picture = Self.pictures[spot]
        let cap = CGSize(width: 118 * unit, height: 50 * unit)
        let isDown = configuration.isPressed
        ZStack {
            PortalPictures.table("\(isDown ? "pressed" : "go")-\(spot)-\(spot == 0 ? lamp : "off")")
                .resizable()
                .frame(width: picture.width / 2.4 * k, height: picture.height / 2.4 * k)
                .offset(x: frame.w / 2 + (picture.midX - 1212) / 2.4 * k - frame.see(seat).x,
                        y: frame.h / 2 + (picture.midY - 840) / 2.4 * k - frame.see(seat).y)
            configuration.label
                .font(PortalStyle.font(29 * unit))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 1.5 * unit, y: unit)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: cap.width, height: cap.height)
                .projectionEffect(frame.plane(at: seat, size: cap, z: (isDown ? 7.8 : 13.3) * (spot == 0 ? 1 : 0.8)))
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

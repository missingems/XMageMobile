import SwiftUI

struct PortalSideOrbs: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let k = frame.k
        let at = frame.spot(PortalLayout.orb.x, PortalLayout.orb.up)
        let ball = PortalBall.orb(k, width: 74)
        ZStack {
            let count = model.orb.sides.count
            ForEach(Array(model.orb.sides.enumerated()), id: \.element.title) { index, action in
                let across = CGFloat(index) - CGFloat(count - 1) / 2
                Button {
                    touch.run(action.command)
                } label: {
                    VStack(spacing: -8 * k) {
                        Color.clear
                            .modifier(PortalEngraving(art: "emblem", ball: ball, hue: action.tone == .danger ? 1 : 0,
                                                      quiet: action.tone == .secondary ? 0.45 : 0))
                            .offset(x: -4 * k, y: 6.7 * k)
                            .frame(width: 60 * k, height: 54 * k)
                        Text(action.title)
                            .font(PortalStyle.font(max(15 * k, 12)))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.horizontal, 9 * k)
                            .padding(.vertical, 3 * k)
                            .background(.black.opacity(0.82), in: .capsule)
                    }
                    .frame(width: (count > 1 ? 84 : 120) * k)
                    .contentShape(.rect)
                }
                .buttonStyle(PortalPress())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(action.title)
                .position(x: at.x + across * 86 * k, y: at.y + 108 * k)
                .transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.2), value: model.orb.sides.map(\.title))
    }
}

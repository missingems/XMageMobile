import SwiftUI

struct PortalActions: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let k = frame.k
        let orb = model.orb
        let height = max(44 * k, 40)
        let at = PortalLayout.action
        VStack(spacing: 6 * k) {
            if let action = orb.action {
                Button { touch.run(action.command) } label: {
                    if action.command == .cancelSkip {
                        Label(action.title, systemImage: "xmark").labelStyle(.titleAndIcon)
                    } else {
                        Text(action.title)
                    }
                }
                .buttonStyle(PortalPill(tone: action.command == .cancelSkip ? .dark : orb.isAmber ? .amber : .blue, height: height, width: 126 * k))
                .accessibilityHint(action.command == .cancelSkip ? "Stops yielding" : "")
                .disabled(orb.isHeld)
                .opacity(orb.isHeld ? 0.45 : 1)
                .transition(.scale(scale: 0.7).combined(with: .opacity))
            }
            ForEach(orb.sides, id: \.title) { action in
                Button(action.title) { touch.run(action.command) }
                    .buttonStyle(PortalPill(tone: .dark, height: height * 0.82, width: 112 * k))
                    .transition(.scale(scale: 0.7).combined(with: .opacity))
            }
        }
        .frame(width: 140 * k, height: 220 * k, alignment: .top)
        .position(x: frame.w / 2 + at.x * k, y: frame.h / 2 + at.y * k - height / 2 + 110 * k)
        .animation(.snappy(duration: 0.2), value: orb.action?.title)
        .animation(.snappy(duration: 0.2), value: orb.sides.map(\.title))
        .animation(.easeOut(duration: 0.2), value: orb.isHeld)
    }
}

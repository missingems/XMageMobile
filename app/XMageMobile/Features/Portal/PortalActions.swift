import SwiftUI

struct PortalActions: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let orb = model.orb
        let main = frame.seat(PortalLayout.action.x, PortalLayout.action.up)
        ZStack {
            Button { if let action = orb.action { touch.run(action.command) } } label: {
                if orb.action?.command == .cancelSkip {
                    Label(orb.action?.title ?? "", systemImage: "xmark").labelStyle(.titleAndIcon)
                } else {
                    Text(orb.action?.title ?? "")
                }
            }
            .buttonStyle(PortalGoKey(tone: tone(orb), seat: main, frame: frame))
            .accessibilityHint(orb.action?.command == .cancelSkip ? "Stops yielding" : "")
            .accessibilityHidden(orb.action == nil)
            .disabled(orb.action == nil || orb.isHeld)
            .animation(.easeOut(duration: 0.2), value: tone(orb))
            .position(frame.see(main))
            ForEach(Array(orb.sides.enumerated()), id: \.element.title) { index, action in
                let seat = frame.seat(PortalLayout.action.x, PortalLayout.action.up - 78 - CGFloat(index) * 70)
                Button(action.title) { touch.run(action.command) }
                    .buttonStyle(PortalGoKey(tone: .dark, seat: seat, frame: frame, scale: 0.8))
                    .position(frame.see(seat))
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: orb.sides.map(\.title))
    }

    private func tone(_ orb: PortalOrb) -> PortalPill.Tone {
        guard let action = orb.action, !orb.isHeld, action.command != .cancelSkip else { return .dark }
        return orb.isAmber ? .amber : .blue
    }
}

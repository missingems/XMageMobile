import SwiftUI

struct PortalActions: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let orb = model.orb
        let main = PortalGoKey.seat(0, in: frame)
        ZStack {
            Button { if let action = orb.action { touch.run(action.command) } } label: {
                if orb.action?.command == .cancelSkip {
                    Label(orb.action?.title ?? "", systemImage: "xmark").labelStyle(.titleAndIcon)
                } else {
                    Text(orb.action?.title ?? "")
                }
            }
            .buttonStyle(PortalGoKey(tone: tone(orb), frame: frame))
            .accessibilityHint(orb.action?.command == .cancelSkip ? "Stops yielding" : "")
            .accessibilityHidden(orb.action == nil)
            .disabled(orb.action == nil || orb.isHeld)
            .animation(.easeOut(duration: 0.2), value: tone(orb))
            .position(frame.see(main))
            ForEach(Array(orb.sides.enumerated()), id: \.element.title) { index, action in
                let seat = PortalGoKey.seat(index + 1, in: frame)
                Button(action.title) { touch.run(action.command) }
                    .buttonStyle(PortalGoKey(tone: .dark, place: index + 1, frame: frame))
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

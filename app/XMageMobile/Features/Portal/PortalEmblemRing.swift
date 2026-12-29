import SwiftUI

struct PortalEmblemRing: View, Equatable {
    let glow: Color
    let quiet: Bool
    let phase: TurnPhase?
    let k: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(glow, lineWidth: 5 * k)
                .frame(width: 118 * k, height: 118 * k)
                .blur(radius: 5 * k)
                .opacity(quiet ? 0.15 : 0.9)
            ForEach(0..<6, id: \.self) { i in
                let angle = CGFloat(i) / 6 * 2 * .pi
                let current = phase?.rawValue ?? -1
                let on = current == i
                Circle()
                    .fill(on ? .white : glow.opacity(0.6))
                    .frame(width: (on ? 12 : 8) * k, height: (on ? 12 : 8) * k)
                    .shadow(color: glow, radius: on ? 7 * k : 0)
                    .opacity(on ? 1 : i < current ? 0.8 : 0)
                    .offset(x: sin(angle) * 67.5 * k, y: -cos(angle) * 67.5 * k)
            }
        }
        .accessibilityHidden(true)
    }
}

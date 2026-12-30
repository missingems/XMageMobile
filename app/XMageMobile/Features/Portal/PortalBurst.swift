import SwiftUI

struct PortalBurst: View {
    let hit: PortalHit
    let k: CGFloat

    @State private var go = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white, lineWidth: go ? 1 : 10)
                .frame(width: 120 * k, height: 120 * k)
                .scaleEffect(go ? 1.5 : 0.3)
                .opacity(go ? 0 : 0.9)
            if hit.amount > 0 {
                Text("−\(hit.amount)")
                    .font(PortalStyle.font(34 * max(k, 0.8)))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14 * k)
                    .padding(.vertical, 3 * k)
                    .background(PortalStyle.danger, in: .capsule)
                    .keyframeAnimator(initialValue: (0.4, 1.0, 0.0), repeating: false) { view, value in
                        view.scaleEffect(value.0).opacity(value.1).offset(y: value.2)
                    } keyframes: { _ in
                        KeyframeTrack(\.0) { SpringKeyframe(1.0, duration: 0.3, spring: .bouncy) }
                        KeyframeTrack(\.1) {
                            LinearKeyframe(1, duration: 0.9)
                            LinearKeyframe(0, duration: 0.25)
                        }
                        KeyframeTrack(\.2) {
                            LinearKeyframe(0, duration: 0.6)
                            CubicKeyframe(-18 * k, duration: 0.55)
                        }
                    }
            }
        }
        .onAppear { withAnimation(.easeOut(duration: 0.55)) { go = true } }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

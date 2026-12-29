import SwiftUI

struct PortalGlobe: View, Equatable {
    let art: String
    let life: Int
    let level: CGFloat
    let ball: PortalBall

    var body: some View {
        Color.clear
            .frame(width: ball.size.width, height: ball.size.height)
            .keyframeAnimator(initialValue: (0.0, 0.0, 0.0), trigger: life) { _, value in
                PortalScript(text: "\(life)", ball: ball, wide: 1.14, tall: 1.2, scale: 1.8)
                    .modifier(PortalEngraving(art: art, ball: ball, level: level, phase: value.0, swell: value.1, flash: value.2, solid: 1))
                    .animation(.spring(duration: 0.9, bounce: 0.2), value: level)
            } keyframes: { _ in
                KeyframeTrack(\.0) { LinearKeyframe(14, duration: 2.4) }
                KeyframeTrack(\.1) {
                    CubicKeyframe(0.07, duration: 0.25)
                    CubicKeyframe(0, duration: 2.1)
                }
                KeyframeTrack(\.2) {
                    LinearKeyframe(0.35, duration: 0.08)
                    CubicKeyframe(0, duration: 0.7)
                }
            }
    }
}

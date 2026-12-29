import SwiftUI

struct PortalDie: View, Equatable {
    enum Tone {
        case mine, theirs

        var deep: Color {
            self == .mine ? Color(red: 0.01, green: 0.07, blue: 0.34) : Color(red: 0.26, green: 0.005, blue: 0.015)
        }

        var bright: Color {
            self == .mine ? Color(red: 0.12, green: 0.50, blue: 1) : Color(red: 0.95, green: 0.12, blue: 0.09)
        }
    }

    let text: String
    let tone: Tone
    let reach: CGFloat
    var rolls = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var before: String?
    @State private var tumbles = 0

    static func == (a: PortalDie, b: PortalDie) -> Bool {
        a.text == b.text && a.tone == b.tone && a.reach == b.reach && a.rolls == b.rolls
    }

    var body: some View {
        let side = reach * 2.9
        Color.clear
            .frame(width: side, height: side)
            .keyframeAnimator(initialValue: PortalTumble(), trigger: tumbles) { _, tumble in
                PortalDieFace(text: tumble.angle < .pi ? before ?? text : text, tone: tone, reach: reach, angle: tumble.angle)
                    .scaleEffect(1 + tumble.lift * 0.14)
                    .offset(y: -tumble.lift * reach * 0.42)
            } keyframes: { _ in
                KeyframeTrack(\.angle) {
                    LinearKeyframe(0, duration: 0.01)
                    CubicKeyframe(2 * .pi, duration: 0.75)
                }
                KeyframeTrack(\.lift) {
                    CubicKeyframe(1, duration: 0.28)
                    CubicKeyframe(0, duration: 0.30)
                    CubicKeyframe(0.14, duration: 0.09)
                    CubicKeyframe(0, duration: 0.09)
                }
            }
            .onChange(of: text) { old, _ in
                before = old
                roll()
            }
            .onChange(of: rolls) {
                before = text
                roll()
            }
            .allowsHitTesting(false)
    }

    private func roll() {
        if !reduceMotion { tumbles += 1 }
    }
}

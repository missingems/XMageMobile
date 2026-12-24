import SwiftUI

struct FallingBits: View {
    let isVictory: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let time = reduceMotion ? 3.0 : timeline.date.timeIntervalSince(start)
                var random = SeededRandom(UInt64(isVictory ? 17 : 29))
                for index in 0..<(isVictory ? 46 : 60) {
                    let x = random.unit() * size.width
                    let delay = random.unit() * 2.5
                    let speed = isVictory ? 70 + random.unit() * 90 : 8 + random.unit() * 22
                    let phase = random.unit() * 6.28
                    let scale = 0.6 + random.unit() * 0.7
                    let spread = random.unit()
                    let alpha = random.unit()
                    let travel = (time - delay) * speed + (isVictory ? 0 : spread * size.height)
                    guard travel > 0 else { continue }
                    let y = travel.truncatingRemainder(dividingBy: size.height + 60) - 30
                    let sway = sin(time * 1.3 + phase) * (isVictory ? 18 : 8)
                    var piece = context
                    piece.translateBy(x: x + sway, y: y)
                    if isVictory {
                        piece.rotate(by: .radians(sin(time * 2 + phase) * 0.8))
                        piece.scaleBy(x: abs(cos(time * 2.4 + phase)) * scale + 0.12, y: scale)
                        let card = Path(roundedRect: CGRect(x: -8, y: -11, width: 16, height: 22), cornerRadius: 3)
                        let color = [Theme.ember, Theme.brassLight, Theme.azure, Theme.mint, Theme.rose][index % 5]
                        piece.fill(card, with: .color(color.opacity(0.9)))
                        piece.stroke(card, with: .color(Theme.parchment), lineWidth: 1.2)
                    } else {
                        let dust = Path(ellipseIn: CGRect(x: -2 * scale, y: -2 * scale, width: 4 * scale, height: 4 * scale))
                        piece.fill(dust, with: .color(Theme.parchment.opacity(0.15 + alpha * 0.3)))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

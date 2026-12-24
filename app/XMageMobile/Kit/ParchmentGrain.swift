import SwiftUI

struct ParchmentGrain: View {
    var seed: UInt64 = 11

    var body: some View {
        Canvas { context, size in
            let bounds = Path(CGRect(origin: .zero, size: size))
            context.fill(bounds, with: .color(Theme.parchment))
            var random = SeededRandom(seed)
            let count = Int(size.width * size.height / 900)
            for _ in 0..<min(count, 700) {
                let radius = 0.4 + random.unit() * 1.4
                let spot = CGRect(x: random.unit() * size.width, y: random.unit() * size.height, width: radius, height: radius)
                context.fill(Path(ellipseIn: spot), with: .color(Theme.brassDark.opacity(0.08 + random.unit() * 0.16)))
            }
            context.fill(bounds, with: .radialGradient(
                Gradient(colors: [.clear, Theme.parchmentDark.opacity(0.75)]),
                center: CGPoint(x: size.width / 2, y: size.height / 2),
                startRadius: min(size.width, size.height) * 0.35,
                endRadius: max(size.width, size.height) * 0.72))
        }
    }
}

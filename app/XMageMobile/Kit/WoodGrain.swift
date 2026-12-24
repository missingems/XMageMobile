import SwiftUI

struct WoodGrain: View {
    var seed: UInt64 = 7
    var light = Theme.walnutLight
    var dark = Theme.walnutDark

    var body: some View {
        Canvas { context, size in
            var random = SeededRandom(seed)
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [light, Theme.walnut, Theme.walnut]),
                                               startPoint: .zero, endPoint: CGPoint(x: size.width * 0.3, y: size.height)))
            var y = -6.0
            while y < size.height + 6 {
                var path = Path()
                let amplitude = 1.5 + random.unit() * 4
                let phase = random.unit() * 6
                let wave = 90 + random.unit() * 200
                path.move(to: CGPoint(x: 0, y: y))
                var x = 0.0
                while x <= size.width + 20 {
                    path.addLine(to: CGPoint(x: x, y: y + sin(x / wave * 6 + phase) * amplitude))
                    x += 20
                }
                let isLight = random.unit() > 0.62
                context.stroke(path, with: .color((isLight ? light : dark).opacity(0.18 + random.unit() * 0.28)),
                               lineWidth: 0.6 + random.unit() * 2.2)
                y += 4 + random.unit() * 8
            }
        }
    }
}

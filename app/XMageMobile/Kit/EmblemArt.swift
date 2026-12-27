import SwiftUI

struct EmblemArt: View {
    let emblem: Emblem

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                Canvas { context, size in
                    let bounds = Path(CGRect(origin: .zero, size: size))
                    context.fill(bounds, with: .radialGradient(
                        Gradient(colors: [emblem.light, emblem.dark]),
                        center: CGPoint(x: size.width * 0.38, y: size.height * 0.3),
                        startRadius: 0, endRadius: size.width * 0.82))
                    var random = SeededRandom(UInt64(emblem.id + 3))
                    for _ in 0..<14 {
                        var stroke = Path()
                        let start = CGPoint(x: random.unit() * size.width, y: random.unit() * size.height)
                        stroke.move(to: start)
                        stroke.addQuadCurve(
                            to: CGPoint(x: start.x + (random.unit() - 0.5) * size.width * 0.8,
                                        y: start.y + (random.unit() - 0.5) * size.height * 0.5),
                            control: CGPoint(x: random.unit() * size.width, y: random.unit() * size.height))
                        context.stroke(stroke, with: .color((random.unit() > 0.5 ? emblem.light : emblem.dark).opacity(0.38)),
                                       style: StrokeStyle(lineWidth: size.width * (0.04 + random.unit() * 0.1), lineCap: .round))
                    }
                }
                Image(systemName: emblem.symbol)
                    .resizable()
                    .scaledToFit()
                    .fontWeight(.bold)
                    .frame(width: side * 0.54, height: side * 0.54)
                    .foregroundStyle(Theme.parchment)
                    .shadow(color: emblem.dark, radius: 0, y: side * 0.03)
                    .shadow(color: .black.opacity(0.4), radius: side * 0.05, y: side * 0.04)
            }
        }
    }
}

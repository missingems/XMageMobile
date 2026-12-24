import SwiftUI

struct Bokeh: View {
    var body: some View {
        Canvas { context, size in
            var random = SeededRandom(UInt64(5))
            for shelf in [0.3, 0.62] {
                let y = size.height * shelf
                context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 9)), with: .color(.black.opacity(0.35)))
                var x = 0.0
                while x < size.width {
                    let width = 14 + random.unit() * 34
                    let height = 22 + random.unit() * 54
                    let tone = [Theme.walnutDark, Theme.ink, Theme.slate][Int(random.next() % 3)]
                    let jar = CGRect(x: x, y: y - height, width: width, height: height)
                    context.drawLayer { layer in
                        layer.addFilter(.blur(radius: 3))
                        layer.fill(Path(roundedRect: jar, cornerRadius: random.unit() * width * 0.4), with: .color(tone.opacity(0.55)))
                    }
                    x += width + random.unit() * 30
                }
            }
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 5))
                layer.blendMode = .plusLighter
                for _ in 0..<26 {
                    let radius = 5 + random.unit() * 22
                    let spot = CGRect(x: random.unit() * size.width, y: random.unit() * size.height * 0.72,
                                      width: radius * 2, height: radius * 2)
                    let tone = random.unit() > 0.3 ? Color(red: 1, green: 0.68, blue: 0.3) : Theme.azure
                    layer.fill(Path(ellipseIn: spot), with: .color(tone.opacity(0.05 + random.unit() * 0.17)))
                }
            }
        }
        .drawingGroup()
    }
}

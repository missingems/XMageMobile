import SwiftUI

struct ArrowShape: View {
    let arrow: TableArrow

    var body: some View {
        Canvas { context, _ in
            let from = arrow.from
            let to = arrow.to
            let distance = hypot(to.x - from.x, to.y - from.y)
            guard distance > 30 else { return }
            let control = arrow.bend ?? CGPoint(x: (from.x + to.x) / 2, y: min(from.y, to.y) - min(70, distance * 0.28))
            let angle = atan2(to.y - control.y, to.x - control.x)
            let head = arrow.width * 2.3
            let neck = CGPoint(x: to.x - cos(angle) * head * 0.8, y: to.y - sin(angle) * head * 0.8)
            var path = Path()
            path.move(to: from)
            path.addQuadCurve(to: neck, control: control)
            var tip = Path()
            tip.move(to: to)
            tip.addLine(to: CGPoint(x: to.x - cos(angle - 0.55) * head, y: to.y - sin(angle - 0.55) * head))
            tip.addLine(to: CGPoint(x: to.x - cos(angle + 0.55) * head, y: to.y - sin(angle + 0.55) * head))
            tip.closeSubpath()
            context.stroke(path, with: .color(Theme.ink.opacity(0.75)), style: StrokeStyle(lineWidth: arrow.width + 4, lineCap: .round))
            context.stroke(tip, with: .color(Theme.ink.opacity(0.75)), style: StrokeStyle(lineWidth: 4, lineJoin: .round))
            context.stroke(path, with: .color(arrow.color), style: StrokeStyle(lineWidth: arrow.width, lineCap: .round))
            context.fill(tip, with: .color(arrow.color))
        }
        .allowsHitTesting(false)
    }
}

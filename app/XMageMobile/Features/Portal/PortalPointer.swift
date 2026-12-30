import SwiftUI

struct PortalPointer: View {
    let from: CGPoint
    let to: CGPoint
    let color: Color
    let k: CGFloat

    var body: some View {
        let control = CGPoint(x: (from.x + to.x) / 2 + (from.y - to.y) * 0.18, y: (from.y + to.y) / 2 - abs(from.x - to.x) * 0.16 - 14)
        let angle = atan2(to.y - control.y, to.x - control.x)
        let length = 15 * k
        let path = Path { path in
            path.move(to: from)
            path.addQuadCurve(to: to, control: control)
            path.move(to: CGPoint(x: to.x - cos(angle - 0.6) * length, y: to.y - sin(angle - 0.6) * length))
            path.addLine(to: to)
            path.addLine(to: CGPoint(x: to.x - cos(angle + 0.6) * length, y: to.y - sin(angle + 0.6) * length))
        }
        ZStack {
            path.stroke(.black.opacity(0.35), style: .init(lineWidth: 8 * k, lineCap: .round, lineJoin: .round))
            path.stroke(color, style: .init(lineWidth: 4.5 * k, lineCap: .round, lineJoin: .round))
        }
        .allowsHitTesting(false)
    }
}

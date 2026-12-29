import SwiftUI

nonisolated struct PortalFrame: Equatable, Sendable {
    let w: CGFloat
    let h: CGFloat
    let k: CGFloat
    let e: CGFloat
    let c: CGFloat
    let m: CGFloat = 0.8

    init(_ size: CGSize) {
        w = size.width
        h = size.height
        k = min(size.width / 951, size.height / 669)
        e = sin(35 * .pi / 180) / (1025 * max(k, 0.01))
        c = cos(35 * .pi / 180)
    }

    func seat(_ x: CGFloat, _ up: CGFloat) -> CGPoint {
        CGPoint(x: w / 2 + x * k, y: h / 2 - up * k)
    }

    func see(_ point: CGPoint) -> CGPoint {
        let up = h / 2 - point.y
        let q = 1 + up * e
        return CGPoint(x: w / 2 + m * (point.x - w / 2) / q, y: h / 2 - m * up * c / q)
    }

    func unsee(_ point: CGPoint) -> CGPoint {
        let y = h / 2 - point.y
        let up = y / (m * c - y * e)
        return CGPoint(x: w / 2 + (point.x - w / 2) * (1 + up * e) / m, y: h / 2 - up)
    }

    func lift(_ z: CGFloat, at seat: CGPoint) -> PortalLift {
        let height = 1025 * c
        let grow = height / (height - z) - 1
        let foot = CGPoint(x: w / 2, y: h / 2 + 1025 * sin(35 * .pi / 180) * k)
        return PortalLift(scale: 1 + grow, offset: CGSize(width: (seat.x - foot.x) * grow, height: (seat.y - foot.y) * grow))
    }

    func spot(_ x: CGFloat, _ up: CGFloat) -> CGPoint {
        see(seat(x, up))
    }

    func plane(at seat: CGPoint, size: CGSize, z: CGFloat = 0) -> ProjectionTransform {
        let seen = see(seat)
        let there = CGAffineTransform(translationX: seat.x - size.width / 2, y: seat.y - size.height / 2)
        let back = CGAffineTransform(translationX: size.width / 2 - seen.x, y: size.height / 2 - seen.y)
        return ProjectionTransform(there).concatenating(tilt(z).plane).concatenating(ProjectionTransform(back))
    }

    func tilt(_ z: CGFloat = 0) -> PortalTilt {
        let a = 1 - z * k * c * e / sin(35 * .pi / 180) + e * h / 2
        return PortalTilt(m11: m, m21: -e * w / 2, m31: w / 2 * (a - m), m22: m * c - e * h / 2,
                          m32: h / 2 * (a - m * c) - m * z * k * sin(35 * .pi / 180), m23: -e, m33: a)
    }
}

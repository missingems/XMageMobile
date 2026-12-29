import Foundation

nonisolated struct PortalBall: Equatable, Sendable {
    let size: CGSize
    let box: CGRect

    init(_ size: CGSize, _ minX: CGFloat, _ minY: CGFloat, _ maxX: CGFloat, _ maxY: CGFloat) {
        self.size = size
        box = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    var mid: CGPoint { CGPoint(x: size.width * box.midX, y: size.height * box.midY) }
    var reach: CGPoint { CGPoint(x: size.width * box.width / 2, y: size.height * box.height / 2) }

    static func orb(_ k: CGFloat, width: CGFloat = 128) -> PortalBall {
        PortalBall(CGSize(width: width * k, height: width * 0.875 * k), 0.211, 0.041, 0.893, 0.75)
    }
}

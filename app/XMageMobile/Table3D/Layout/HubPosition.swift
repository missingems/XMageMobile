import CoreGraphics

nonisolated enum HubPosition: Hashable, Sendable {
    case bottom, left, top, right

    func edge(of hub: CGRect) -> CGPoint {
        switch self {
        case .bottom: CGPoint(x: hub.midX, y: hub.maxY + 2)
        case .top: CGPoint(x: hub.midX, y: hub.minY - 2)
        case .left: CGPoint(x: hub.minX - 2, y: hub.midY)
        case .right: CGPoint(x: hub.maxX + 2, y: hub.midY)
        }
    }

    static func positions(_ count: Int) -> [HubPosition] {
        count == 3 ? [.bottom, .left, .right] : [.bottom, .left, .top, .right]
    }
}

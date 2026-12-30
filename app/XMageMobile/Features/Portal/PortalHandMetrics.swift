import Foundation

nonisolated enum PortalHandMetrics {
    static func width(_ frame: PortalFrame) -> CGFloat {
        108 * frame.k
    }

    static func gap(count: Int, frame: PortalFrame) -> CGFloat {
        width(frame) * min(0.7, 3.5 / CGFloat(max(count - 1, 1)))
    }
}

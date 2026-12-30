import Foundation

nonisolated struct PortalHit: Identifiable, Equatable, Sendable {
    let id = UUID()
    let at: CGPoint
    let amount: Int
}

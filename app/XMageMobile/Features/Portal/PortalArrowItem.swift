import Foundation

nonisolated struct PortalArrowItem: Identifiable, Equatable, Sendable {
    let id: String
    var from: CGPoint
    var to: CGPoint
    var danger: Bool
}

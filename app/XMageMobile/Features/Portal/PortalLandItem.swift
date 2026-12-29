import Foundation

nonisolated struct PortalLandItem: Identifiable, Equatable, Sendable {
    let id: String
    var name: String
    var art: PortalArt
    var mana: [PortalMana]
    var cardIds: [String]
    var total: Int
    var ready: Int
    var outline: PortalOutline?
    var centre: CGPoint = .zero
    var width: CGFloat = 0
}

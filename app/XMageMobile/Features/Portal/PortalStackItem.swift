import Foundation

nonisolated struct PortalStackItem: Identifiable, Equatable, Sendable {
    let id: String
    var art: PortalArt
    var mine: Bool
    var depth: Int
    var outline: PortalOutline?
    var label: String
    var ability: PortalAbility?
}

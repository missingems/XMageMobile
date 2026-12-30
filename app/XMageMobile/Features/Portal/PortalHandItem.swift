import Foundation

nonisolated struct PortalHandItem: Identifiable, Equatable, Sendable {
    let id: String
    var art: PortalArt
    var outline: PortalOutline?
    var isPermanent: Bool
    var label: String
}

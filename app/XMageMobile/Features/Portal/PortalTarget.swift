import Foundation

nonisolated enum PortalTarget: Equatable, Sendable {
    case hand(String)
    case piece(String)
    case land(String)
    case stack(String)
    case pile(PortalPileItem.Kind, String)
    case seat(String)
}

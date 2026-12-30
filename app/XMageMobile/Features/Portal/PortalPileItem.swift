import Foundation

nonisolated struct PortalPileItem: Identifiable, Equatable, Sendable {
    enum Kind: String, Equatable, Sendable {
        case library, graveyard, exile, command
    }

    let kind: Kind
    let playerId: String
    var art: PortalArt?
    var count: Int
    var outline: PortalOutline?
    var centre: CGPoint = .zero
    var width: CGFloat = 0
    var rise = CGSize.zero
    var label: String

    var id: String { "\(playerId)|\(kind.rawValue)" }
}

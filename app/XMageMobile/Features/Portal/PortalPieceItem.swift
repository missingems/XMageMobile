import Foundation

nonisolated struct PortalPieceItem: Identifiable, Equatable, Sendable {
    let id: String
    var art: PortalArt
    var mine: Bool
    var stat: PortalStat?
    var tokens: [PortalToken] = []
    var isFlying = false
    var isAssigned = false
    var lift = PortalLift()
    var count = 1
    var tapped = false
    var forward = false
    var outline: PortalOutline?
    var label: String
    var attachments: [PortalAttachmentItem] = []
    var centre: CGPoint = .zero
    var width: CGFloat = 0
}

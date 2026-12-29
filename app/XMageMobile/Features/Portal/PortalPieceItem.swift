import Foundation

nonisolated struct PortalPieceItem: Identifiable, Equatable, Sendable {
    let id: String
    var art: PortalArt
    var mine: Bool
    var stat: String?
    var hurt = false
    var counters: [String] = []
    var count = 1
    var tapped = false
    var forward = false
    var outline: PortalOutline?
    var label: String
    var attachments: [PortalAttachmentItem] = []
    var centre: CGPoint = .zero
    var width: CGFloat = 0
}

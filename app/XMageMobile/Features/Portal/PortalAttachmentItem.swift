import Foundation

nonisolated struct PortalAttachmentItem: Identifiable, Equatable, Sendable {
    let id: String
    var art: PortalArt
    var outline: PortalOutline?
}

import Foundation

struct PortalContents: Equatable {
    var mine: [PortalPieceItem] = []
    var theirs: [PortalPieceItem] = []
    var myLands: [PortalLandItem] = []
    var theirLands: [PortalLandItem] = []
    var piles: [PortalPileItem] = []
    var hand: [PortalHandItem] = []
    var stack: [PortalStackItem] = []
    var seats: [PortalSeatItem] = []
    var arrows: [PortalArrowItem] = []
    var marker: CGRect?
    var spots: [String: CGPoint] = [:]
    var slots: [String: PortalSlot] = [:]

    var me: PortalSeatItem? { seats.first(where: \.mine) }
    var them: PortalSeatItem? { seats.first { !$0.mine } }
}

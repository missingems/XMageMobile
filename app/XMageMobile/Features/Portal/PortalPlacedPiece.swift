import SwiftUI

struct PortalPlacedPiece: View {
    let item: PortalPieceItem
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let moving = model.drag.held == .piece(item.id)
        PortalPieceView(item: item, raised: moving || item.forward, touch: touch)
            .equatable()
            .modifier(PortalHover(item: item))
            .position(moving ? model.drag.point : item.centre)
            .zIndex(moving ? 5 : item.isAssigned ? 2 : item.isFlying ? 1 : 0)
    }
}

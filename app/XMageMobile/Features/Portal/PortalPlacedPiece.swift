import SwiftUI

struct PortalPlacedPiece: View {
    let item: PortalPieceItem
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let moving = model.drag.held == .piece(item.id)
        PortalPieceView(item: item, raised: moving || item.forward, touch: touch)
            .equatable()
            .position(moving ? model.drag.point : item.centre)
            .zIndex(moving ? 5 : 0)
    }
}

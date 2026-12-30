import SwiftUI

struct PortalPilesLayer: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        ZStack {
            ForEach(model.piles) { item in
                PortalPileView(item: item, touch: touch)
                    .equatable()
            }
        }
    }
}

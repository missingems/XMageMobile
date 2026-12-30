import SwiftUI

struct PortalArrowsLayer: View {
    let model: PortalModel

    var body: some View {
        ZStack {
            ForEach(model.arrows) { arrow in
                PortalPointer(from: arrow.from, to: arrow.to, color: arrow.danger ? PortalStyle.danger : PortalStyle.accent, k: model.frame.k)
                    .transition(.opacity)
            }
            PortalDragArrow(model: model)
        }
        .allowsHitTesting(false)
    }
}

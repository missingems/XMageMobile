import SwiftUI

struct PortalDragArrow: View {
    let model: PortalModel

    var body: some View {
        if let from = model.drag.arrowFrom {
            PortalPointer(from: from, to: model.drag.point, color: model.drag.arrowValid ? PortalStyle.accent : .white, k: model.frame.k)
        }
    }
}

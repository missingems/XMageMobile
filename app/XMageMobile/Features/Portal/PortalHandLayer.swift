import SwiftUI

struct PortalHandLayer: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let count = model.hand.count
        let drop = (model.isPaying && model.targetsHand.isEmpty ? 62 : 34) * model.frame.k
        ZStack {
            ForEach(Array(model.hand.enumerated()), id: \.element.id) { index, item in
                PortalHandCard(item: item, index: index, count: count, drop: drop, model: model, touch: touch)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

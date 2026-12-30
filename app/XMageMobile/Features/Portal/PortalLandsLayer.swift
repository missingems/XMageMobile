import SwiftUI

struct PortalLandsLayer: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        ZStack {
            ForEach(model.theirLands) { item in
                PortalLandView(item: item, k: model.frame.k, touch: touch)
                    .equatable()
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
            ForEach(model.myLands) { item in
                PortalLandView(item: item, k: model.frame.k, touch: touch)
                    .equatable()
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
    }
}

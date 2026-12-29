import SwiftUI

struct PortalBurstsLayer: View {
    let model: PortalModel

    var body: some View {
        ZStack {
            ForEach(model.hits) { hit in
                PortalBurst(hit: hit, k: model.frame.k).position(hit.at)
            }
        }
        .allowsHitTesting(false)
    }
}

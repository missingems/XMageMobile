import SwiftUI

struct PortalPiecesLayer: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        ZStack {
            if let marker = model.marker {
                RoundedRectangle(cornerRadius: marker.width * 0.06, style: .continuous)
                    .fill(.white.opacity(0.14))
                    .stroke(.white.opacity(0.9), lineWidth: 3)
                    .frame(width: marker.width, height: marker.height)
                    .scaleEffect(y: 1.12)
                    .position(x: marker.midX, y: marker.midY)
                    .animation(.snappy(duration: 0.2), value: marker)
                    .allowsHitTesting(false)
            }
            ForEach(model.theirs) { item in
                PortalPlacedPiece(item: item, model: model, touch: touch)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
            ForEach(model.mine) { item in
                PortalPlacedPiece(item: item, model: model, touch: touch)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
    }
}

import SwiftUI

struct PortalBoard: View {
    let model: PortalModel
    let touch: PortalTouch
    let chrome: GameChrome

    var body: some View {
        let frame = model.frame
        let k = frame.k
        ZStack {
            PortalScenery(model: model, chrome: chrome)
            LinearGradient(stops: [.init(color: Color(red: 0.42, green: 0.04, blue: 0.02).opacity(0.62), location: 0.06),
                                   .init(color: Color(red: 0.35, green: 0.03, blue: 0.02).opacity(0), location: 0.5)],
                           startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
            PortalPictures.table("board")
                .resizable()
                .frame(width: 1010 * k, height: 700 * k)
                .position(x: frame.w / 2, y: frame.h / 2)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            Color.clear
                .contentShape(.rect)
                .onTapGesture { touch.felt() }
                .accessibilityHidden(true)
            ZStack {
                PortalTheirHand(model: model, touch: touch)
                PortalLandsLayer(model: model, touch: touch)
                PortalPilesLayer(model: model, touch: touch)
                PortalPiecesLayer(model: model, touch: touch)
            }
            .frame(width: frame.w, height: frame.h)
            .projectionEffect(frame.tilt().plane)
            PortalCoinsLayer(model: model)
                .frame(width: frame.w, height: frame.h)
                .projectionEffect(frame.tilt(11).plane)
                .allowsHitTesting(false)
            PortalLifeLayer(model: model)
            PortalSeatLayer(model: model, touch: touch)
        }
    }
}

import SwiftUI

struct PortalTable: View {
    nonisolated static let space = "portal"

    let model: PortalModel
    let touch: PortalTouch
    let chrome: GameChrome
    let revealed: [RevealedGroup]

    var body: some View {
        let frame = model.frame
        ZStack {
            Color.black
            PortalBoard(model: model, touch: touch, chrome: chrome)
                .keyframeAnimator(initialValue: CGFloat.zero, trigger: model.shakes) { view, x in
                    view.offset(x: x, y: -x * 0.6)
                } keyframes: { _ in
                    LinearKeyframe(4, duration: 0.04)
                    LinearKeyframe(-3, duration: 0.05)
                    LinearKeyframe(1.5, duration: 0.05)
                    LinearKeyframe(0, duration: 0.06)
                }
            PortalCaption(model: model)
            PortalHandLayer(model: model, touch: touch)
            PortalStackLayer(model: model, touch: touch)
            PortalArrowsLayer(model: model)
            PortalFanView(model: model, touch: touch)
            PortalEmblem(model: model, touch: touch)
            PortalActions(model: model, touch: touch)
            PortalChatButton(chrome: chrome, size: max(34 * frame.k, 30))
                .position(x: frame.w - 40 * frame.k - 8 - max(44 * frame.k, 40), y: 32 * frame.k + 4)
            PortalMenuButton(model: model, chrome: chrome, revealed: revealed, size: max(34 * frame.k, 30))
                .position(x: frame.w - 40 * frame.k - 8, y: 32 * frame.k + 4)
            PortalBurstsLayer(model: model)
        }
        .coordinateSpace(.named(PortalTable.space))
    }
}

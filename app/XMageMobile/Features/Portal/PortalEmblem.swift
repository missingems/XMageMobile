import SwiftUI

struct PortalEmblem: View {
    let model: PortalModel
    let touch: PortalTouch

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let frame = model.frame
        let orb = model.orb
        let seat = frame.seat(PortalLayout.orb.x, PortalLayout.orb.up)
        let at = frame.see(seat)
        Button {
            touch.tapOrb()
        } label: {
            Color.clear
        }
        .buttonStyle(PortalKey(title: orb.word, isMine: orb.isMine, isThinking: orb.isThinking && scenePhase == .active,
                                opensList: orb.tap != .none, frame: frame))
        .accessibilityLabel((orb.isMine ? "" : "Their ") + orb.word + (orb.isThinking ? ", opponent is thinking" : ""))
        .accessibilityHint(orb.tap == .openFan ? "Choose a step to yield to" : "")
        .position(x: at.x, y: at.y)
    }
}

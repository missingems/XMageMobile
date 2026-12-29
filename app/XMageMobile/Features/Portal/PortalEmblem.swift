import SwiftUI

struct PortalEmblem: View {
    let model: PortalModel
    let touch: PortalTouch
    let chrome: GameChrome
    let revealed: [RevealedGroup]

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let frame = model.frame
        let orb = model.orb
        let seat = frame.seat(PortalLayout.orb.x, PortalLayout.orb.up)
        let at = frame.see(seat)
        Menu {
            TableMenuItems(revealed: revealed, onLog: { chrome.showsLog = true }, onConcede: { chrome.confirmsConcede = true },
                           onReveal: { chrome.reveal($0, in: model) })
        } label: {
            Color.clear
        } primaryAction: {
            touch.tapOrb()
        }
        .buttonStyle(PortalKey(title: orb.word, isMine: orb.isMine, isThinking: orb.isThinking && scenePhase == .active,
                                opensList: orb.tap != .none, frame: frame))
        .menuOrder(.fixed)
        .accessibilityLabel((orb.isMine ? "" : "Their ") + orb.word + (orb.isThinking ? ", opponent is thinking" : ""))
        .accessibilityHint(orb.tap == .openFan ? "Choose a step to yield to" : "")
        .position(x: at.x, y: at.y)
    }
}

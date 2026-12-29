import SwiftUI

struct PortalEmblem: View {
    let model: PortalModel
    let touch: PortalTouch
    let chrome: GameChrome
    let revealed: [RevealedGroup]

    @Environment(\.scenePhase) private var scenePhase
    @State private var rolls = 0

    var body: some View {
        let frame = model.frame
        let k = frame.k
        let orb = model.orb
        let at = frame.see(frame.seat(PortalLayout.orb.x, PortalLayout.orb.up))
        Menu {
            TableMenuItems(revealed: revealed, onLog: { chrome.showsLog = true }, onConcede: { chrome.confirmsConcede = true },
                           onReveal: { chrome.reveal($0, in: model) })
        } label: {
            ZStack {
                PortalDie(text: orb.phase.map { "\($0.rawValue + 1)" } ?? "", tone: orb.isMine ? .mine : .theirs, reach: 51 * k, rolls: rolls)
                    .equatable()
                    .frame(width: 110 * k, height: 104 * k)
                Text(orb.word)
                    .font(PortalStyle.font(max(18 * k, 14)))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.75), radius: 2, y: 1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: 112 * k)
                    .offset(y: 60 * k)
            }
            .contentShape(.rect)
        } primaryAction: {
            touch.tapOrb()
        }
        .buttonStyle(PortalPress())
        .menuOrder(.fixed)
        .accessibilityLabel((orb.isMine ? "" : "Their ") + orb.word + (orb.isThinking ? ", opponent is thinking" : ""))
        .position(x: at.x, y: at.y - 9 * k)
        .task(id: orb.isThinking && scenePhase == .active) {
            guard orb.isThinking, scenePhase == .active else { return }
            while !Task.isCancelled {
                rolls += 1
                try? await Task.sleep(for: .seconds(2.4))
            }
        }
    }
}

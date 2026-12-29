import SwiftUI

struct PortalMenuButton: View {
    let model: PortalModel
    let chrome: GameChrome
    let revealed: [RevealedGroup]
    let size: CGFloat

    var body: some View {
        Menu {
            TableMenuItems(revealed: revealed, onLog: { chrome.showsLog = true }, onConcede: { chrome.confirmsConcede = true },
                           onLeave: { chrome.confirmsLeave = true }, onReveal: { chrome.reveal($0, in: model) })
        } label: {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))
                .frame(width: size, height: size)
                .background(.black.opacity(0.45), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(PortalPress())
        .menuOrder(.fixed)
        .accessibilityLabel("Game Menu")
    }
}

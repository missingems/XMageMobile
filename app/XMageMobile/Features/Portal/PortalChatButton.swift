import SwiftUI

struct PortalChatButton: View {
    let chrome: GameChrome
    let size: CGFloat

    var body: some View {
        Button {
            SoundBox.shared.play(.panelOpen)
            chrome.showsChat.toggle()
        } label: {
            Image(systemName: "bubble.fill")
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))
                .frame(width: size, height: size)
                .background(.black.opacity(0.45), in: .circle)
                .overlay(alignment: .topTrailing) { ChatBadge(channel: .game) }
                .contentShape(.circle)
        }
        .buttonStyle(PortalPress())
        .accessibilityLabel("Chat")
    }
}

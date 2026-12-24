import SwiftUI

struct ChatButton: View {
    var channel: ChatChannel = .lobby

    @Environment(ShellRouter.self) private var router

    var body: some View {
        Button {
            router.openChat(true)
        } label: {
            Image(systemName: "bubble.left.and.bubble.right.fill")
        }
        .buttonStyle(.round(46))
        .overlay(alignment: .topTrailing) { ChatBadge(channel: channel) }
        .accessibilityLabel("Chat")
    }
}

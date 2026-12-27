import SwiftUI

struct ChatBadge: View {
    let channel: ChatChannel

    @Environment(GameStore.self) private var store

    var body: some View {
        let count = ChatReads.shared.unread(store.lines(in: channel), in: channel)
        if count > 0 {
            Text(count > 99 ? "99+" : "\(count)")
                .font(.body(13, weight: .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 5)
                .frame(minWidth: 21, minHeight: 21)
                .background(Theme.rose, in: .capsule)
                .overlay { Capsule().strokeBorder(Theme.brassLight, lineWidth: 1.5) }
                .offset(x: 6, y: -6)
                .allowsHitTesting(false)
                .accessibilityLabel("\(count) unread")
        }
    }
}

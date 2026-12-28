import SwiftUI

struct ChatLine: View {
    let line: ChatMessage

    var body: some View {
        if line.isSystem {
            Text(line.text).font(.footnote).foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(line.isMine ? "You" : line.user).font(.footnote).foregroundStyle(.secondary)
                Text(line.text)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

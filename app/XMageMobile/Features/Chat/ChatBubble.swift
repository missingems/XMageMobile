import SwiftUI

struct ChatBubble: View {
    let line: ChatMessage
    var onMute: (() -> Void)?

    var body: some View {
        if line.isSystem {
            Text(line.text)
                .font(.body(13))
                .italic()
                .foregroundStyle(Theme.ink.opacity(0.65))
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        } else {
            HStack(alignment: .bottom, spacing: 7) {
                if line.isMine {
                    Spacer(minLength: 34)
                } else {
                    Menu {
                        if let onMute {
                            Button("Mute \(line.user)", systemImage: "speaker.slash.fill", action: onMute)
                        }
                    } label: {
                        Medallion(name: line.user, diameter: 30)
                            .frame(width: 34, height: 40)
                            .contentShape(.rect)
                    }
                    .accessibilityLabel("Options for \(line.user)")
                }
                VStack(alignment: .leading, spacing: 1) {
                    if !line.isMine {
                        Text(line.user)
                            .font(.body(13, weight: .heavy))
                            .foregroundStyle(Theme.brassDark)
                    }
                    Text(line.text)
                        .font(.body(15))
                        .foregroundStyle(line.isMine ? Theme.parchment : Theme.ink)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(line.isMine ? Theme.slate : Color.white.opacity(0.55), in: .rect(cornerRadius: 13))
                if !line.isMine {
                    Spacer(minLength: 24)
                }
            }
        }
    }
}

import SwiftUI

struct ChatPanel: View {
    let channel: ChatChannel

    @Environment(GameStore.self) private var store
    @State private var draft = ""

    private static let phrases = ["Good luck!", "Nice one!", "Thinking…", "Oops!", "Good game!"]

    var body: some View {
        VStack(spacing: 8) {
            messages
            if !store.mutedPlayers.isEmpty {
                muted
            }
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(Self.phrases, id: \.self) { phrase in
                        Button {
                            send(phrase)
                        } label: {
                            Text(phrase)
                                .font(.body(14, weight: .bold))
                                .foregroundStyle(Theme.parchment)
                                .padding(.horizontal, 12)
                                .frame(height: 36)
                                .background(Theme.walnut, in: .capsule)
                                .overlay { Capsule().strokeBorder(Theme.brass, lineWidth: 1.2) }
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.press)
                    }
                }
            }
            .scrollIndicators(.hidden)
            HStack(spacing: 8) {
                ParchmentField(prompt: "Say something", text: $draft) { send(draft) }
                Button {
                    send(draft)
                } label: {
                    Image(systemName: "paperplane.fill")
                }
                .buttonStyle(.round(44))
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Send")
            }
        }
    }

    private var messages: some View {
        let lines = store.lines(in: channel)
        return ScrollView {
            LazyVStack(spacing: 6) {
                if lines.isEmpty {
                    Text(channel == .lobby ? "The room is quiet. Say hello." : "Nothing said yet.")
                        .font(.body(14))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .padding(.top, 24)
                }
                ForEach(lines) { line in
                    ChatBubble(line: line) { store.setMuted(line.user, true) }
                }
            }
            .padding(8)
        }
        .defaultScrollAnchor(.bottom)
        .scrollDismissesKeyboard(.interactively)
        .background {
            RoundedRectangle(cornerRadius: 14)
                .fill(Theme.parchment)
                .strokeBorder(Theme.brassDark, lineWidth: 2)
        }
        .clipShape(.rect(cornerRadius: 14))
        .onAppear { ChatReads.shared.markRead(lines, in: channel) }
        .onChange(of: lines.count) { ChatReads.shared.markRead(store.lines(in: channel), in: channel) }
    }

    private var muted: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(store.mutedPlayers.sorted(), id: \.self) { name in
                    Button {
                        store.setMuted(name, false)
                    } label: {
                        Label("Unmute \(name)", systemImage: "speaker.slash.fill")
                            .font(.body(13, weight: .bold))
                            .foregroundStyle(Theme.parchment)
                            .frame(minHeight: 32)
                    }
                    .buttonStyle(.press)
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func send(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        store.say(text, in: channel)
        SoundBox.shared.play(.chatPop, volume: 0.7)
        draft = ""
    }
}

import SwiftUI

struct ChatColumn: View {
    let channel: ChatChannel

    @Environment(GameStore.self) private var store
    @State private var draft = ""

    var body: some View {
        let lines = store.lines(in: channel)
        let title = channel == .lobby ? "Chat" : "Table Chat"
        List {
            Section {
                ForEach(lines) { line in
                    ChatLine(line: line)
                        .listRowSeparator(.hidden)
                        .contextMenu {
                            if !line.isMine, !line.isSystem {
                                Button("Mute \(line.user)", systemImage: "speaker.slash") { store.setMuted(line.user, true) }
                            }
                        }
                }
            } header: {
                ColumnHeader(title)
            }
            if !store.mutedPlayers.isEmpty {
                Section("Muted") {
                    ForEach(store.mutedPlayers.sorted(), id: \.self) { name in
                        LabeledContent(name) { Button("Unmute") { store.setMuted(name, false) } }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .environment(\.defaultMinListRowHeight, 10)
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        .scrollDismissesKeyboard(.interactively)
        .overlay { if lines.isEmpty { ContentUnavailableView("No Messages", systemImage: "bubble.left.and.bubble.right") } }
        .safeAreaInset(edge: .bottom) { field }
        .columnTitle(title)
        .onAppear {
            if channel == .lobby { store.watchLobbyChat(true) }
            ChatReads.shared.markRead(lines, in: channel)
        }
        .onDisappear { if channel == .lobby { store.watchLobbyChat(false) } }
        .onChange(of: lines.count) { ChatReads.shared.markRead(store.lines(in: channel), in: channel) }
    }

    private var field: some View {
        HStack(spacing: 8) {
            TextField("Message", text: $draft)
                .onSubmit(send)
                .submitLabel(.send)
            Button("Send", systemImage: "arrow.up.circle.fill", action: send)
                .labelStyle(.iconOnly)
                .font(.title2)
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(minHeight: 50)
        .glassEffect(.regular.interactive())
        .padding(.horizontal, 10)
        .padding(.bottom, 16)
    }

    private func send() {
        store.say(draft, in: channel)
        draft = ""
    }
}

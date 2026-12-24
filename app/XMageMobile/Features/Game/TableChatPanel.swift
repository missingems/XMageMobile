import SwiftUI

struct TableChatPanel: View {
    let unit: CGFloat
    let onClose: () -> Void

    @Environment(GameStore.self) private var store
    @State private var draft = ""

    private static let quick = ["Good luck!", "Nice one.", "Thinking…", "Oops.", "Good game!"]

    var body: some View {
        GamePanel {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Table Talk").font(.display(17))
                    Spacer()
                    Button(action: onClose) { Image(systemName: "xmark") }
                        .accessibilityLabel("Close chat")
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(store.gameChat) { line in
                            Text("\(Text(line.user).bold()): \(line.text)")
                                .font(.system(size: 13, design: .rounded))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .defaultScrollAnchor(.bottom)
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(Self.quick, id: \.self) { line in
                            Button(line) { store.say(line, in: .game) }
                                .buttonStyle(.game(.secondary, size: 12))
                        }
                    }
                    .padding(.vertical, 2)
                }
                .scrollIndicators(.hidden)
                TextField("Say something", text: $draft)
                    .textFieldStyle(.roundedBorder)
                    .foregroundStyle(.primary)
                    .submitLabel(.send)
                    .onSubmit {
                        store.say(draft, in: .game)
                        draft = ""
                    }
            }
        }
        .frame(width: 270 * min(unit, 1.2))
        .padding(.vertical, 12)
    }
}

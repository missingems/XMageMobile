import SwiftUI

struct StatusCharm: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router

    var body: some View {
        let status = ConnectionStatus(store)
        Button {
            router.show(.connection)
        } label: {
            HStack(spacing: 7) {
                Circle()
                    .fill(status.color)
                    .frame(width: 11, height: 11)
                    .shadow(color: status.color, radius: 5)
                Text(status.title)
                    .font(.body(13, weight: .bold))
                    .foregroundStyle(Theme.parchment)
            }
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background {
                Capsule()
                    .fill(Theme.ink.opacity(0.8))
                    .strokeBorder(Theme.brassDark, lineWidth: 1.5)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel("Connection: \(status.title)")
        .accessibilityHint("Shows details")
    }
}

import SwiftUI

struct ConnectionLostOverlay: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        if store.isReconnecting {
            panel(title: "Reconnecting…", detail: "Hold tight. Your game is waiting.") {
                ProgressView()
                    .tint(Theme.parchment)
            }
        } else if case let .failed(reason) = store.phase {
            panel(title: "Connection Lost", detail: reason) {
                HStack(spacing: 12) {
                    Button("Leave") { store.leaveGame() }
                        .buttonStyle(.game(.secondary, size: 17))
                    Button("Retry") { store.reconnect() }
                        .buttonStyle(.game(.primary, size: 19))
                }
            }
        }
    }

    private func panel(title: String, detail: String, @ViewBuilder actions: () -> some View) -> some View {
        TableModal(dimming: 0.55) {
            GamePanel {
                VStack(spacing: 12) {
                    Text(title)
                        .font(.display(22))
                    Text(detail)
                        .font(.body(14, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                    actions()
                }
            }
            .frame(maxWidth: 420)
        }
    }
}

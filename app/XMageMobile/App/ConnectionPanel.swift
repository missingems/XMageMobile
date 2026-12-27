import SwiftUI

struct ConnectionPanel: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @AppStorage("serverHost") private var serverHost = "xmage.today"

    var body: some View {
        let status = ConnectionStatus(store)
        TitledPanel(title: status.title, onClose: router.dismiss) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(status.color)
                        .frame(width: 16, height: 16)
                        .shadow(color: status.color, radius: 6)
                    Text(status.detail)
                        .font(.body(15, weight: .semibold))
                        .lineLimit(4)
                }
                Text("Server \(serverHost)\(store.xmageVersion.map { " · XMage \($0)" } ?? "")")
                    .font(.body(13, weight: .bold))
                    .foregroundStyle(Theme.brassLight)
                HStack(spacing: 12) {
                    Button("Server Settings") {
                        router.dismiss()
                        router.go(.settings(.advanced))
                    }
                    .buttonStyle(.game(.secondary, size: 17))
                    if status.isTrouble {
                        Button("Try Again") {
                            ConnectionKeeper.shared.restart(store)
                            router.dismiss()
                        }
                        .buttonStyle(.game(.primary, size: 17))
                    }
                }
            }
        }
        .frame(maxWidth: 460)
    }
}

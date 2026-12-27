import SwiftUI

struct AdvancedPane: View {
    private let updater = EngineUpdater.shared
    @Environment(GameStore.self) private var store
    @AppStorage("serverHost") private var serverHost = "xmage.today"
    @AppStorage("serverPort") private var serverPort = 17171
    @AppStorage("usesMacBridge") private var usesMacBridge = false
    @AppStorage("bridgeHost") private var bridgeHost = "localhost"
    @AppStorage("bridgePort") private var bridgePort = 8765

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            row("XMage server", host: $serverHost, port: $serverPort)
            Toggle("Use a Mac bridge", isOn: $usesMacBridge)
                .font(.body(16, weight: .bold))
                .toggleStyle(.enamel)
            if usesMacBridge {
                row("Bridge", host: $bridgeHost, port: $bridgePort)
            }
            if !usesMacBridge {
                EngineStatusRow(installed: updater.installedVersion ?? "missing", stateText: updater.detail) { updater.check() }
            }
            HStack {
                Text(ConnectionStatus(store).detail)
                    .font(.body(13, weight: .semibold))
                    .lineLimit(2)
                Spacer()
                Button("Reconnect") { ConnectionKeeper.shared.restart(store) }
                    .buttonStyle(.game(.primary, size: 16))
                    .disabled(store.phase.isBusy || serverHost.isEmpty)
            }
        }
    }

    private func row(_ title: String, host: Binding<String>, port: Binding<Int>) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.display(17))
                .foregroundStyle(Theme.brassLight)
                .frame(width: 130, alignment: .leading)
            ParchmentField(prompt: "Address", text: host, keyboard: .URL)
            ParchmentField(prompt: "Port", text: Binding(get: { String(port.wrappedValue) },
                                                         set: { if let value = Int($0) { port.wrappedValue = value } }),
                           keyboard: .numberPad)
                .frame(width: 96)
        }
    }
}

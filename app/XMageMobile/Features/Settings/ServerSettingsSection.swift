import SwiftUI

struct ServerSettingsSection: View {
    @Environment(GameStore.self) private var store
    @AppStorage("serverHost") private var serverHost = "xmage.today"
    @AppStorage("serverPort") private var serverPort = 17171
    @AppStorage("usesMacBridge") private var usesMacBridge = false
    @AppStorage("bridgeHost") private var bridgeHost = "localhost"
    @AppStorage("bridgePort") private var bridgePort = 8765

    private let updater = EngineUpdater.shared

    var body: some View {
        Section {
            address("Server", $serverHost)
            port($serverPort)
            Button("Reconnect") { ConnectionKeeper.shared.restart(store) }
                .disabled(store.phase.isBusy || serverHost.isEmpty)
        } header: {
            ColumnHeader("Server")
        } footer: {
            Text(status)
        }
        Section {
            Toggle("Use a Mac Bridge", isOn: $usesMacBridge)
            if usesMacBridge {
                address("Bridge", $bridgeHost)
                port($bridgePort)
            }
        }
        if !usesMacBridge {
            Section {
                LabeledContent("Rules Engine", value: updater.installedVersion ?? "Missing")
                Button("Check for Update", action: updater.check)
            } footer: {
                Text(updater.detail)
            }
        }
    }

    private var status: String {
        if store.isReconnecting { return "Reconnecting." }
        return switch store.phase {
        case .idle: "Not connected."
        case .reachingBridge, .loggingIn: "Connecting."
        case .lobby, .startingGame, .playing: "Connected as \(store.username ?? PlayerProfile.name)."
        case let .failed(message): message
        }
    }

    private func address(_ title: String, _ text: Binding<String>) -> some View {
        LabeledContent(title) {
            TextField("Address", text: text)
                .multilineTextAlignment(.trailing)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    private func port(_ value: Binding<Int>) -> some View {
        LabeledContent("Port") {
            TextField("Port", value: value, format: .number.grouping(.never))
                .multilineTextAlignment(.trailing)
                .keyboardType(.numberPad)
        }
    }
}

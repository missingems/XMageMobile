import SwiftUI

struct EngineStatusSection: View {
    private let updater = EngineUpdater.shared

    var body: some View {
        Section {
            LabeledContent("Engine", value: updater.installedVersion.map { "XMage \($0)" } ?? "Missing")
            Button("Check for Engine Update") { updater.check() }
        } footer: {
            Text(detail)
        }
        .task { updater.check() }
    }

    private var detail: String {
        switch updater.state {
        case .idle: ""
        case .checking: "Checking for an update…"
        case let .downloading(fraction): "Downloading… \(fraction.formatted(.percent.precision(.fractionLength(0))))"
        case let .ready(version): updater.needsRelaunch ? "XMage \(version) is ready. Close and reopen the app to use it." : "XMage \(version) is ready."
        case .upToDate: "Up to date."
        case let .failed(message): message
        }
    }
}

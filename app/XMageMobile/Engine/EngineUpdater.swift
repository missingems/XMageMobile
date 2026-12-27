import Foundation
import Observation
import os

@Observable
final class EngineUpdater {
    static let shared = EngineUpdater()
    nonisolated static let manifestURL = "https://missingems.github.io/XMageMobile/engine/manifest.json"

    private static let log = Logger(subsystem: "com.missingems.XMageMobile", category: "engine")

    private(set) var state: EngineUpdateState = .idle
    private(set) var installedVersion: String?
    private(set) var needsRelaunch = false

    private let store = EnginePackStore.shared

    var detail: String {
        switch state {
        case .idle: "Updates itself when the servers move on."
        case .checking: "Checking for an update…"
        case let .downloading(fraction): "Downloading… \(fraction.formatted(.percent.precision(.fractionLength(0))))"
        case let .ready(version): needsRelaunch ? "\(version) is ready. Close and reopen the app to use it." : "\(version) is ready."
        case .upToDate: "Up to date."
        case let .failed(message): message
        }
    }

    private init() {
        refreshInstalledVersion()
    }

    func refreshInstalledVersion() {
        installedVersion = (EmbeddedEngine.shared.bootedPack ?? store.current(host: EmbeddedEngine.hostVersion))?.pack.tag
    }

    func check() {
        switch state {
        case .checking, .downloading: return
        default: break
        }
        state = .checking
        Task { await run() }
    }

    private func run() async {
        do {
            let address = UserDefaults.standard.string(forKey: "engineManifest") ?? Self.manifestURL
            guard let url = URL(string: address) else { throw EngineError.badManifest }
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 200
            guard status == 200 else { throw EngineError.badResponse(status) }
            let manifest = try EngineManifest(data: data)
            let host = EmbeddedEngine.hostVersion
            let installed = store.current(host: host)
            guard let pack = manifest.newest(host: host, after: installed?.pack.revision ?? 0, excluding: store.rejected) else {
                finish(installed)
                return
            }
            guard let source = pack.url.flatMap({ URL(string: $0.absoluteString, relativeTo: url) }), let size = pack.size else {
                throw EngineError.badManifest
            }
            state = .downloading(0)
            Self.log.notice("Downloading engine pack \(pack.revision) from \(source.absoluteString)")
            let file = try await EngineDownload.file(from: source, expected: size) { fraction in
                Task { @MainActor in
                    EngineUpdater.shared.report(fraction)
                }
            }
            defer { try? FileManager.default.removeItem(at: file) }
            try store.install(pack, from: file)
            finish(store.current(host: host))
        } catch {
            Self.log.error("Engine update failed: \(error.localizedDescription)")
            state = .failed(error.localizedDescription)
        }
    }

    private func report(_ fraction: Double) {
        if case .downloading = state {
            state = .downloading(fraction)
        }
    }

    private func finish(_ installed: InstalledPack?) {
        let booted = EmbeddedEngine.shared.bootedPack
        refreshInstalledVersion()
        guard let installed, installed.isDownloaded, installed.pack.revision != booted?.pack.revision else {
            needsRelaunch = false
            state = .upToDate
            Self.log.notice("Engine is up to date")
            return
        }
        needsRelaunch = booted != nil
        state = .ready(installed.pack.tag)
        Self.log.notice("Engine pack \(installed.pack.revision) ready, relaunch needed: \(self.needsRelaunch)")
    }
}

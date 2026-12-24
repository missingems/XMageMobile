import CryptoKit
import Foundation
import os

nonisolated final class EnginePackStore: Sendable {
    static let shared = EnginePackStore(
        directory: URL.applicationSupportDirectory.appending(path: "Engine", directoryHint: .isDirectory),
        bundle: Bundle.main.url(forResource: "EnginePack", withExtension: nil))

    private static let log = Logger(subsystem: "com.missingems.XMageMobile", category: "engine")

    private let directory: URL
    private let bundle: URL?
    private let lock = OSAllocatedUnfairLock()

    init(directory: URL, bundle: URL?) {
        self.directory = directory
        self.bundle = bundle
    }

    var bundled: InstalledPack? {
        guard let bundle,
              let data = try? Data(contentsOf: bundle.appending(path: "engine.json")),
              let pack = try? JSONDecoder().decode(EnginePack.self, from: data) else { return nil }
        return InstalledPack(pack: pack, file: bundle.appending(path: "engine.jar"), isDownloaded: false)
    }

    var rejected: Set<Int> {
        lock.withLock { record().rejected }
    }

    func current(host: Int) -> InstalledPack? {
        lock.withLock {
            var record = record()
            let bundled = bundled
            guard let pack = record.downloaded else { return bundled }
            let file = file(for: pack)
            let superseded = pack.revision <= (bundled?.pack.revision ?? 0)
            let broken = record.failedBoots >= 2 || !matches(file, pack)
            if superseded || broken {
                if broken {
                    record.rejected.insert(pack.revision)
                    Self.log.error("Dropping engine pack \(pack.revision)")
                }
                record.downloaded = nil
                record.failedBoots = 0
                try? FileManager.default.removeItem(at: file)
                save(record)
                return bundled
            }
            guard pack.minHost <= host else { return bundled }
            return InstalledPack(pack: pack, file: file, isDownloaded: true)
        }
    }

    func willBoot(_ installed: InstalledPack) {
        guard installed.isDownloaded else { return }
        lock.withLock {
            var record = record()
            record.failedBoots += 1
            save(record)
        }
    }

    func didBoot(_ installed: InstalledPack) {
        guard installed.isDownloaded else { return }
        lock.withLock {
            var record = record()
            record.failedBoots = 0
            save(record)
        }
    }

    func install(_ pack: EnginePack, from temporary: URL) throws {
        guard let size = try temporary.resourceValues(forKeys: [.fileSizeKey]).fileSize, size == pack.size else {
            throw EngineError.badSize
        }
        guard matches(temporary, pack) else { throw EngineError.badHash }
        try lock.withLockUnchecked {
            var record = record()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = file(for: pack)
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.moveItem(at: temporary, to: destination)
            if let previous = record.downloaded, previous.revision != pack.revision {
                try? FileManager.default.removeItem(at: file(for: previous))
            }
            record.downloaded = pack
            record.failedBoots = 0
            save(record)
        }
    }

    private func file(for pack: EnginePack) -> URL {
        directory.appending(path: "engine-\(pack.revision).jar")
    }

    private func matches(_ file: URL, _ pack: EnginePack) -> Bool {
        guard let data = try? Data(contentsOf: file, options: .mappedIfSafe) else { return false }
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == pack.sha256?.lowercased()
    }

    private func record() -> EnginePackRecord {
        guard let data = try? Data(contentsOf: directory.appending(path: "state.json")),
              let record = try? JSONDecoder().decode(EnginePackRecord.self, from: data) else { return EnginePackRecord() }
        return record
    }

    private func save(_ record: EnginePackRecord) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(record).write(to: directory.appending(path: "state.json"), options: .atomic)
        } catch {
            Self.log.error("Couldn't save the engine state: \(error.localizedDescription)")
        }
    }
}

import Foundation
import Observation

@Observable
final class DeckShelf {
    static let shared = DeckShelf()

    private(set) var bundled: [DeckSummary] = []
    private(set) var imported: [DeckSummary] = []

    @ObservationIgnored private var roots: [URL] = []
    @ObservationIgnored private var lists: [String: DeckList] = [:]
    @ObservationIgnored private let folder = URL.applicationSupportDirectory.appending(path: "Decks", directoryHint: .isDirectory)

    private init() {
        roots = ["decks", "sample-decks"].compactMap { Bundle.main.url(forResource: $0, withExtension: nil) }
        bundled = Self.scan(roots)
        reloadImported()
    }

    var all: [DeckSummary] { imported + bundled }

    var folders: [String] {
        let names = Set(all.map(\.folder))
        let first = [DeckSummary.mine, DeckSummary.imported, "Commander", "AI"].filter(names.contains)
        return first + names.subtracting(first).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    var own: [DeckSummary] { imported + bundled.filter { $0.folder == DeckSummary.mine } }

    func samples(for format: String) -> [DeckSummary] {
        bundled.filter { $0.folder == (FormatRules.isCommander(format) ? "Commander" : "AI") }
    }

    func summary(_ id: String) -> DeckSummary? {
        all.first { $0.id == id }
    }

    func list(_ id: String) -> DeckList? {
        if let cached = lists[id] { return cached }
        guard let url = url(for: id), let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let name = url.deletingPathExtension().lastPathComponent
        let list = DeckParser.parse(text, name: summary(id)?.name ?? name)
        lists[id] = list
        return list
    }

    func choice(_ id: String) -> DeckChoice {
        if id.isEmpty { return .random }
        if id.hasPrefix(DeckSummary.importedPrefix) {
            guard let list = list(id) else { return .random }
            return .text(name: list.name, list: list.dck)
        }
        return .library(id)
    }

    func title(_ id: String) -> String {
        if id.isEmpty { return "Surprise Deck" }
        if let summary = summary(id) { return summary.name }
        let file = id.split(separator: "/").last.map(String.init) ?? id
        return file.hasSuffix(".dck") ? String(file.dropLast(4)) : file
    }

    @discardableResult
    func save(_ list: DeckList, replacing id: String? = nil) -> String {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let key = id ?? DeckSummary.importedPrefix + UUID().uuidString
        let file = folder.appending(path: String(key.dropFirst(DeckSummary.importedPrefix.count)) + ".dck")
        try? list.dck.write(to: file, atomically: true, encoding: .utf8)
        lists[key] = nil
        reloadImported()
        return key
    }

    func rename(_ id: String, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, var list = list(id) else { return }
        list.name = trimmed
        save(list, replacing: id)
    }

    func delete(_ id: String) {
        guard let url = url(for: id), id.hasPrefix(DeckSummary.importedPrefix) else { return }
        try? FileManager.default.removeItem(at: url)
        lists[id] = nil
        reloadImported()
    }

    private func url(for id: String) -> URL? {
        if id.hasPrefix(DeckSummary.importedPrefix) {
            return folder.appending(path: String(id.dropFirst(DeckSummary.importedPrefix.count)) + ".dck")
        }
        return roots.map { $0.appending(path: id) }.first { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
    }

    private func reloadImported() {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        imported = files.filter { $0.pathExtension == "dck" }.compactMap { file -> DeckSummary? in
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { return nil }
            let id = DeckSummary.importedPrefix + file.deletingPathExtension().lastPathComponent
            return DeckSummary(id: id, name: DeckParser.parse(text, name: "Deck").name, folder: DeckSummary.imported)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func scan(_ roots: [URL]) -> [DeckSummary] {
        var seen: Set<String> = []
        var found: [DeckSummary] = []
        for root in roots {
            let base = root.path(percentEncoded: false)
            guard let walker = FileManager.default.enumerator(atPath: base) else { continue }
            while let path = walker.nextObject() as? String {
                guard path.hasSuffix(".dck"), seen.insert(path).inserted else { continue }
                let parts = path.split(separator: "/").map(String.init)
                let file = parts.last ?? path
                found.append(DeckSummary(id: path, name: String(file.dropLast(4)),
                                         folder: parts.count > 1 ? parts[0] : DeckSummary.mine))
            }
        }
        return found.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

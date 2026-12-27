import Foundation

nonisolated struct InstalledPack: Hashable, Sendable {
    let pack: EnginePack
    let file: URL
    let isDownloaded: Bool
}

import Foundation

nonisolated struct EnginePack: Codable, Hashable, Sendable {
    let tag: String
    let build: String
    let revision: Int
    let minHost: Int
    var url: URL?
    var sha256: String?
    var size: Int?
    var notes: String?
}

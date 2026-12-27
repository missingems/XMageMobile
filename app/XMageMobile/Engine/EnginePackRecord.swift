import Foundation

nonisolated struct EnginePackRecord: Codable, Sendable {
    var downloaded: EnginePack?
    var failedBoots = 0
    var rejected: Set<Int> = []
}

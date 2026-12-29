import Foundation

nonisolated struct PortalSeatItem: Identifiable, Equatable, Sendable {
    let id: String
    var name: String
    var mine: Bool
    var life: Int
    var level: CGFloat
    var colors: [String]
    var art: PortalArt?
    var isActive: Bool
    var isLegal: Bool
    var handCount: Int
    var clock: GameClock?
    var stats: [PlayerStat]
}

import Foundation

nonisolated struct TurnStops: Codable, Hashable, Sendable {
    enum Step: String, Codable, CaseIterable, Sendable {
        case upkeep, draw, main1, beforeCombat, endOfCombat, main2, endOfTurn
    }

    static let standard = TurnStops(yours: [.main1, .main2], theirs: [.endOfTurn])

    var yours: Set<Step>
    var theirs: Set<Step>
    var attackers = true
    var blockers = true
    var stack = true

    var fields: [String: Any] {
        ["yours": yours.map(\.rawValue).sorted(), "theirs": theirs.map(\.rawValue).sorted(),
         "attackers": attackers, "blockers": blockers, "stack": stack]
    }
}

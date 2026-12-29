import Foundation

nonisolated struct OnlineTable: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let owner: String
    let ownerRating: Int?
    let gameType: String
    let deckType: String
    let state: String
    let info: String
    let passworded: Bool
    let rated: Bool
    let skill: String?
    let createdAt: Double
    let freeSeats: Int
    let seats: [OnlineSeat]
    var commander: Bool?

    var format: String { Self.formatName(deckType) }

    var isCommander: Bool { commander ?? gameType.localizedStandardContains("Commander") }

    var title: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "\(owner)’s table" : trimmed
    }


    var minutes: Int? {
        guard let match = info.firstMatch(of: /Time:\s*(\d+)\s*m/), let minutes = Int(match.1), minutes > 0 else { return nil }
        return minutes
    }

    var bestOf: Int {
        guard let match = info.firstMatch(of: /Wins:\s*(\d+)/), let wins = Int(match.1), wins > 1 else { return 1 }
        return wins * 2 - 1
    }

    var isReadyToStart: Bool { state == "READY_TO_START" || state == "STARTING" }

    static func formatName(_ deckType: String) -> String {
        for prefix in ["Constructed - ", "Variant Magic - "] where deckType.hasPrefix(prefix) {
            return String(deckType.dropFirst(prefix.count))
        }
        return deckType
    }
}

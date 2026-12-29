import Foundation

nonisolated struct TableDraft: Hashable, Sendable {
    static let id = "draft"

    var name = ""
    var format: String
    var seats = 2
    var computers = 0
    var bestOf = 1
    var password = ""
    var isRanked = false
    var minutes = Self.standardMinutes

    static let standardMinutes = 30
    static let clocks = [0, 10, 15, 20, 25, 30, 45, 60, 90, 120]

    var canBeRanked: Bool { seats == 2 && computers == 0 }
    var countsForRanking: Bool { isRanked && canBeRanked }

    private var info: String {
        [bestOf > 1 ? "Wins:2" : nil, minutes > 0 ? "Time: \(minutes)m" : nil].compactMap(\.self).joined(separator: ", ")
    }

    func table(owner: String) -> OnlineTable {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let people = max(1, seats - computers)
        let chairs = Array(repeating: OnlineSeat(name: "", type: nil, rating: nil), count: people)
            + (0..<computers).map { OnlineSeat(name: computers == 1 ? "Computer" : "Computer \($0 + 1)", type: "Computer", rating: nil) }
        return OnlineTable(id: Self.id, name: trimmed.isEmpty ? "\(owner)’s table" : trimmed, owner: owner, ownerRating: nil, gameType: "",
                           deckType: format, state: "WAITING", info: info, passworded: !password.isEmpty,
                           rated: countsForRanking, skill: nil, createdAt: 0, freeSeats: people, seats: chairs,
                           commander: FormatRules.isCommander(format))
    }
}

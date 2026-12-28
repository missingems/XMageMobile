import Foundation

nonisolated struct TableDraft: Hashable, Sendable {
    static let id = "draft"

    var name = ""
    var format: String
    var seats = 2
    var computers = 0
    var bestOf = 1
    var password = ""

    func table(owner: String) -> OnlineTable {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let people = max(1, seats - computers)
        let chairs = Array(repeating: OnlineSeat(name: "", type: nil, rating: nil), count: people)
            + (0..<computers).map { OnlineSeat(name: computers == 1 ? "Computer" : "Computer \($0 + 1)", type: "Computer", rating: nil) }
        return OnlineTable(id: Self.id, name: trimmed.isEmpty ? "\(owner)’s table" : trimmed, owner: owner, ownerRating: nil, gameType: "",
                           deckType: format, state: "WAITING", info: bestOf > 1 ? "Wins: 2" : "", passworded: !password.isEmpty,
                           rated: false, skill: nil, createdAt: 0, freeSeats: people, seats: chairs,
                           commander: FormatRules.isCommander(format))
    }
}

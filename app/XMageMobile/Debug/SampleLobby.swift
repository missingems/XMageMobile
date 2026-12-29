#if DEBUG
import Foundation

enum SampleLobby {
    static var tables: [OnlineTable] {
        [
            table("1", "Friday night Commander", "Mila", "Commander Free For All", "Variant Magic - Commander", ["Mila", "Tobias", "", ""], minutes: 4),
            table("2", "Chill duel, no counters", "Ravi", "Two Player Duel", "Constructed - Modern", ["Ravi", ""], minutes: 1, info: "Wins: 2, Time: 25m", rated: true),
            table("3", "Secret society", "Ingrid", "Commander Free For All", "Variant Magic - Commander", ["Ingrid", "Sunny", "Kofi", ""], minutes: 12, locked: true),
            table("4", "Pauper practice", "Noor", "Two Player Duel", "Constructed - Pauper", ["Noor", ""], minutes: 0, info: "Wins: 1, Time: 10m", rated: true),
            table("5", "Big pod tonight", "Arlo", "Commander Free For All", "Variant Magic - Freeform Commander", ["Arlo", "Bea", "Cyrus", "Dana"], minutes: 33, info: "Wins: 1, Time: 60m"),
            table("6", "Beginners welcome", "Pip", "Commander Two Player Duel", "Variant Magic - Commander", ["Pip", ""], minutes: 2)
        ]
    }

    static var waiting: OnlineTable {
        table("9", "Planeswalker’s table", "Planeswalker", "Commander Free For All", "Variant Magic - Commander",
              ["Planeswalker", "Mila", "Tobias", ""], minutes: 1)
    }

    static func chat(_ channel: ChatChannel) -> [ChatMessage] {
        [
            ChatMessage(channel: channel, user: "", text: "Mila sat down.", date: .now.addingTimeInterval(-90), isSystem: true),
            ChatMessage(channel: channel, user: "Mila", text: "Anyone up for a four player pod?", date: .now.addingTimeInterval(-60)),
            ChatMessage(channel: channel, user: "Planeswalker", text: "Good luck!", date: .now.addingTimeInterval(-40), isMine: true),
            ChatMessage(channel: channel, user: "Tobias", text: "Give me two minutes, shuffling a new deck.", date: .now.addingTimeInterval(-10))
        ]
    }

    private static func table(_ id: String, _ name: String, _ owner: String, _ type: String, _ deck: String,
                              _ seats: [String], minutes: Int, locked: Bool = false, info: String = "", rated: Bool = false) -> OnlineTable {
        OnlineTable(id: id, name: name, owner: owner, ownerRating: nil, gameType: type, deckType: deck, state: "WAITING",
                    info: info, passworded: locked, rated: rated, skill: nil,
                    createdAt: (Date.now.timeIntervalSince1970 - Double(minutes * 60)) * 1000,
                    freeSeats: seats.filter(\.isEmpty).count,
                    seats: seats.map { OnlineSeat(name: $0, type: nil, rating: nil) })
    }
}
#endif

import Foundation

nonisolated struct ChatMessage: Codable, Identifiable, Hashable, Sendable {
    let id = UUID()
    let channel: ChatChannel
    let user: String
    let text: String
    let time: Double
    let isSystem: Bool
    let isMine: Bool

    enum CodingKeys: String, CodingKey {
        case channel, user, text, time, kind, mine
    }

    var date: Date { Date(timeIntervalSince1970: time / 1000) }

    init(channel: ChatChannel, user: String, text: String, date: Date = .now, isSystem: Bool = false, isMine: Bool = false) {
        self.channel = channel
        self.user = user
        self.text = text
        time = date.timeIntervalSince1970 * 1000
        self.isSystem = isSystem
        self.isMine = isMine
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        channel = ChatChannel(rawValue: try c.decode(String.self, forKey: .channel)) ?? .game
        user = try c.decodeIfPresent(String.self, forKey: .user) ?? ""
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        time = try c.decodeIfPresent(Double.self, forKey: .time) ?? Date.now.timeIntervalSince1970 * 1000
        isSystem = try c.decodeIfPresent(String.self, forKey: .kind) == "system"
        isMine = try c.decodeIfPresent(Bool.self, forKey: .mine) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(channel, forKey: .channel)
        try c.encode(user, forKey: .user)
        try c.encode(text, forKey: .text)
        try c.encode(time, forKey: .time)
        try c.encode(isSystem ? "system" : "talk", forKey: .kind)
        try c.encode(isMine, forKey: .mine)
    }
}

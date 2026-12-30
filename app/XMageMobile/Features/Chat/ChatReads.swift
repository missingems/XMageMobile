import Observation

@Observable
final class ChatReads {
    static let shared = ChatReads()

    private var seen: [ChatChannel: Double] = [:]

    func unread(_ lines: [ChatMessage], in channel: ChatChannel) -> Int {
        let since = seen[channel] ?? 0
        return lines.filter { !$0.isMine && !$0.isSystem && $0.time > since }.count
    }

    func markRead(_ lines: [ChatMessage], in channel: ChatChannel) {
        guard let latest = lines.map(\.time).max(), latest > seen[channel] ?? 0 else { return }
        seen[channel] = latest
    }
}

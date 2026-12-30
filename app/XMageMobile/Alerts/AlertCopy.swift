import Foundation

nonisolated struct AlertCopy: Equatable, Sendable {
    enum Group: String, Sendable {
        case turn, match, chat
    }

    let group: Group
    let title: String
    let body: String

    static func make(_ event: StoreEvent, game: GameState?, latestLog: String?) -> AlertCopy? {
        switch event {
        case .gameStarted:
            return AlertCopy(group: .match, title: "Your match is starting", body: "Take your seat at the table.")
        case let .talk(line):
            guard !line.isMine else { return nil }
            return AlertCopy(group: .chat, title: line.user, body: line.text)
        case let .prompt(prompt):
            let turn = game.map { ", turn \($0.turn)" } ?? ""
            let news = latestLog.map(plain) ?? "The table is waiting for you."
            if prompt.isMulligan {
                return AlertCopy(group: .turn, title: "Your opening hand", body: "Keep or mulligan?")
            }
            if prompt.mode == .block {
                return AlertCopy(group: .turn, title: "You’re under attack\(turn)", body: news)
            }
            if game?.isMyTurn == true {
                return AlertCopy(group: .turn, title: "Your turn\(turn)", body: news)
            }
            return AlertCopy(group: .turn, title: "Your move\(turn)", body: news)
        }
    }

    private static func plain(_ text: String) -> String {
        RulePart.parse(text).map { part in
            switch part {
            case let .text(value): value
            case let .symbol(token): "{\(token)}"
            }
        }.joined()
    }
}

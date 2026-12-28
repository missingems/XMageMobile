import Foundation

nonisolated enum BridgeRequest: Sendable {
    case connect(server: String, port: Int, username: String, restoreSessionId: String?, resumeToken: String?)
    case disconnect
    case reconnect
    case startAIGame(ComputerGameSetup)
    case respondUUID(String)
    case respondBoolean(Bool)
    case respondInteger(Int)
    case respondString(String)
    case respondManaType(String)
    case playerAction(PlayerAction)
    case leaveGame
    case watchTables(Bool)
    case createTable(TableSetup)
    case joinTable(id: String, deck: DeckChoice, password: String?)
    case chatWatch(ChatChannel, on: Bool)
    case chatSend(ChatChannel, text: String)
    case setStops(TurnStops)
    case startTable
    case leaveTable
    case submitDeck(main: [DeckCard], sideboard: [DeckCard])

    private var fields: [String: Any] {
        switch self {
        case let .connect(server, port, username, restoreSessionId, resumeToken):
            Self.compact(["type": "connect", "server": server, "username": username,
                          "restoreSessionId": restoreSessionId, "resumeToken": resumeToken])
                .merging(["port": port]) { _, new in new }
        case .disconnect:
            ["type": "disconnect"]
        case .reconnect:
            ["type": "reconnect"]
        case let .startAIGame(setup):
            setup.fields.merging(["type": "startAIGame"]) { _, new in new }
        case let .respondUUID(id):
            ["type": "respondUUID", "id": id]
        case let .respondBoolean(value):
            ["type": "respondBoolean", "value": value]
        case let .respondInteger(value):
            ["type": "respondInteger", "value": value]
        case let .respondString(value):
            ["type": "respondString", "value": value]
        case let .respondManaType(symbol):
            ["type": "respondManaType", "manaType": symbol]
        case let .playerAction(action):
            ["type": "playerAction", "action": action.rawValue]
        case .leaveGame:
            ["type": "leaveGame"]
        case let .watchTables(on):
            ["type": "watchTables", "on": on]
        case let .createTable(setup):
            setup.fields.merging(["type": "createTable"]) { _, new in new }
        case let .joinTable(id, deck, password):
            Self.compact(["type": "joinTable", "tableId": id, "password": password]).merging(deck.fields) { _, new in new }
        case let .chatWatch(channel, on):
            ["type": "chatWatch", "channel": channel.rawValue, "on": on]
        case let .chatSend(channel, text):
            ["type": "chatSend", "channel": channel.rawValue, "text": text]
        case let .setStops(stops):
            stops.fields.merging(["type": "setStops"]) { _, new in new }
        case .startTable:
            ["type": "startTable"]
        case .leaveTable:
            ["type": "leaveTable"]
        case let .submitDeck(main, sideboard):
            ["type": "submitDeck", "main": main.map(\.fields), "sideboard": sideboard.map(\.fields)]
        }
    }

    private static func compact(_ values: [String: String?]) -> [String: Any] {
        values.compactMapValues { $0 }
    }

    func encoded() throws -> String {
        let data = try JSONSerialization.data(withJSONObject: fields)
        return String(decoding: data, as: UTF8.self)
    }
}

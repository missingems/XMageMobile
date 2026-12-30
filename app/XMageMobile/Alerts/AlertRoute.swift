import Foundation

nonisolated struct AlertRoute: Equatable, Sendable {
    let kind: String
    let gameId: String?

    init(kind: String, gameId: String?) {
        self.kind = kind
        self.gameId = gameId
    }

    init?(userInfo: [AnyHashable: Any]) {
        guard let kind = userInfo["kind"] as? String else { return nil }
        self.kind = kind
        gameId = userInfo["gameId"] as? String
    }

    var userInfo: [String: String] {
        var info = ["kind": kind]
        info["gameId"] = gameId
        return info
    }
}

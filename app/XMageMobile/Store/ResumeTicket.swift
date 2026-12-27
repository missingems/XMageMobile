import Foundation

nonisolated struct ResumeTicket: Codable, Sendable {
    let server: String
    let port: Int
    let username: String
    var sessionId: String?
    var resumeToken: String?
    var isOnlineMatch: Bool?

    private static let key = "resumeTicket"

    static func load(for login: ServerSettings) -> ResumeTicket {
        if let data = UserDefaults.standard.data(forKey: key),
           let ticket = try? JSONDecoder().decode(ResumeTicket.self, from: data),
           ticket.server == login.serverHost, ticket.port == login.serverPort, ticket.username == login.username {
            return ticket
        }
        return ResumeTicket(server: login.serverHost, port: login.serverPort, username: login.username)
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}

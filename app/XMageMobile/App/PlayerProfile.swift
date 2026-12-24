import Foundation

enum PlayerProfile {
    static let defaultName = "Planeswalker"
    static let defaultDeck = "My Decks/Mono-Black Necro.dck"

    static var name: String {
        UserDefaults.standard.string(forKey: "username") ?? defaultName
    }

    static var hasName: Bool {
        UserDefaults.standard.string(forKey: "username") != nil
    }

    static var serverSettings: ServerSettings {
        let defaults = UserDefaults.standard
        return ServerSettings(
            bridgeHost: defaults.string(forKey: "bridgeHost") ?? "localhost",
            bridgePort: defaults.object(forKey: "bridgePort") as? Int ?? 8765,
            serverHost: defaults.string(forKey: "serverHost") ?? "xmage.today",
            serverPort: defaults.object(forKey: "serverPort") as? Int ?? 17171,
            username: name,
            usesMacBridge: defaults.bool(forKey: "usesMacBridge"))
    }

    static func restoreStops(into store: GameStore) {
        guard let data = UserDefaults.standard.data(forKey: "turnStops"),
              let stops = try? JSONDecoder().decode(TurnStops.self, from: data) else { return }
        store.stops = stops
    }

    static func save(_ stops: TurnStops) {
        UserDefaults.standard.set(try? JSONEncoder().encode(stops), forKey: "turnStops")
    }
}

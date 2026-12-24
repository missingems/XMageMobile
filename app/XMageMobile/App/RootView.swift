import SwiftUI

struct RootView: View {
    @State private var store = GameStore()
    #if DEBUG
    @State private var autopilot: Autopilot? = {
        let turns = UserDefaults.standard.integer(forKey: "autopilotTurns")
        return turns > 0 ? Autopilot(turns: turns, holdStep: UserDefaults.standard.string(forKey: "autopilotHoldStep")) : nil
    }()
    #endif

    var body: some View {
        Group {
            if store.isInGame {
                GameScreen()
                    .transition(.opacity)
            } else {
                LobbyView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: store.isInGame)
        .environment(store)
        .task {
            await autoStartIfRequested()
        }
        #if DEBUG
        .onChange(of: store.prompt?.id) {
            guard let prompt = store.prompt, autopilot != nil else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(150))
                guard store.prompt?.id == prompt.id else { return }
                autopilot?.respond(to: prompt, in: store)
            }
        }
        .onChange(of: store.sideboarding?.id) {
            guard let session = store.sideboarding, let mode = UserDefaults.standard.string(forKey: "autoSideboard") else { return }
            Task {
                try? await Task.sleep(for: .seconds(4))
                guard store.sideboarding?.id == session.id else { return }
                let (main, side) = Autopilot.sideboard(session, swap: mode == "swap")
                store.submitSideboard(main: main, sideboard: side)
            }
        }
        #endif
    }

    private func autoStartIfRequested() async {
        let defaults = UserDefaults.standard
        #if DEBUG
        if defaults.bool(forKey: "sampleTable") {
            store.loadSample(SampleGame.state, prompt: SampleGame.prompt)
            return
        }
        #endif
        guard defaults.bool(forKey: "autoStart") else { return }
        store.connect(ServerSettings(
            bridgeHost: defaults.string(forKey: "bridgeHost") ?? "localhost",
            bridgePort: defaults.object(forKey: "bridgePort") as? Int ?? 8765,
            serverHost: defaults.string(forKey: "serverHost") ?? "xmage.today",
            serverPort: defaults.object(forKey: "serverPort") as? Int ?? 17171,
            username: defaults.string(forKey: "username") ?? "Planeswalker",
            usesMacBridge: defaults.bool(forKey: "usesMacBridge")))
        while store.phase != .lobby {
            if case .failed = store.phase { return }
            try? await Task.sleep(for: .milliseconds(200))
        }
        #if DEBUG
        if await autoSeatIfRequested(defaults) { return }
        #endif
        let opponents = max(1, defaults.integer(forKey: "autoOpponents"))
        store.startGame(ComputerGameSetup(
            deck: deckChoice(defaults.string(forKey: "deck")),
            gameType: gameType(defaults.string(forKey: "autoGameType"), players: opponents + 1),
            opponents: opponents,
            opponentDecks: defaults.string(forKey: "opponentDeck").flatMap { $0.isEmpty ? nil : Array(repeating: $0, count: opponents) } ?? []))
    }

    private func deckChoice(_ path: String?) -> DeckChoice {
        path.flatMap { $0.isEmpty ? nil : .library($0) } ?? .random
    }

    private func gameType(_ name: String?, players: Int) -> GameType {
        if let name, let match = store.gameTypes.first(where: { $0.name == name }) { return match }
        return players > 2 ? .commander : .duel
    }

    #if DEBUG
    private func autoSeatIfRequested(_ defaults: UserDefaults) async -> Bool {
        let password = defaults.string(forKey: "autoTablePassword")
        switch defaults.string(forKey: "autoTable") {
        case "create":
            let seats = max(2, defaults.integer(forKey: "autoSeats"))
            store.createTable(TableSetup(
                deck: deckChoice(defaults.string(forKey: "autoTableDeck")),
                gameType: gameType(defaults.string(forKey: "autoGameType"), players: seats),
                deckType: defaults.string(forKey: "autoTableFormat"),
                name: defaults.string(forKey: "autoTableName"),
                password: password,
                seats: seats,
                computers: defaults.integer(forKey: "autoComputers"),
                bestOf: defaults.integer(forKey: "autoBestOf") > 1 ? 3 : 1,
                rated: defaults.bool(forKey: "autoRated")))
            return true
        case "join":
            let owner = defaults.string(forKey: "autoJoinOwner") ?? ""
            for _ in 0..<150 {
                if let table = store.tables.first(where: { $0.owner == owner }) {
                    store.joinTable(table, deck: deckChoice(defaults.string(forKey: "autoTableDeck")), password: password)
                    return true
                }
                try? await Task.sleep(for: .milliseconds(200))
            }
            return true
        case "lobby":
            return true
        default:
            return false
        }
    }
    #endif
}

import Foundation

enum DebugScreens {
    static var importSample: String {
        #if DEBUG
        guard UserDefaults.standard.string(forKey: "screen") == "import" else { return "" }
        return """
        Commander
        1 Atraxa, Praetors' Voice (2X2) 190
        Deck
        1 Sol Ring (C21) 263
        1x Arcane Signet (c21) 236 [Ramp]
        8 Forest
        Lightning Bolt
        """
        #else
        return ""
        #endif
    }

    #if DEBUG
    static func open(_ name: String, store: GameStore, router: BrowserRouter) {
        let shelf = DeckShelf.shared
        var sample = ShellSample()
        sample.tables = SampleLobby.tables
        sample.lobbyChat = SampleLobby.chat(.lobby)
        sample.tableChat = SampleLobby.chat(.table)
        sample.gameChat = SampleLobby.chat(.game)

        switch name {
        case "deck-choice":
            router.tableID = SampleLobby.tables[1].id
        case "players":
            router.tableID = SampleLobby.tables[1].id
            router.deckID = PlayerProfile.defaultDeck
        case "waiting":
            sample.waitingTable = SampleLobby.waiting
        case "new-table":
            router.sheet = .newTable
        case "ranking":
            sample.ratedPlayers = [("Mila", 1904), ("Tobias", 1787), ("Planeswalker", 1642), ("Sunny", 1598)].map(RatedPlayer.init)
            router.place = .ranking
        case "decks":
            router.place = .decks
            router.folder = DeckSummary.mine
            router.shelfDeckID = UserDefaults.standard.string(forKey: "sampleDeck") ?? PlayerProfile.defaultDeck
        case "import":
            router.place = .decks
            router.sheet = .importDeck
        case "chat":
            router.place = .chat
        case "welcome":
            router.sheet = .welcome
        case "offline":
            sample.tables = []
            sample.phase = .failed("Couldn’t reach xmage.today. Check the address or your network.")
        case "problems":
            sample.deckProblems = [DeckProblem(line: "1 Black Lotus", reason: "Banned in Commander.")]
        case "settings":
            router.place = .settings
            router.settingsTab = SettingsTab(rawValue: UserDefaults.standard.string(forKey: "settingsTab") ?? "") ?? .player
        case "prompt-choice", "prompt-ability", "prompt-amount", "prompt-multi", "prompt-pile", "prompt-target", "mulligan", "ask":
            sample.phase = .playing
            sample.game = SampleStates.duel
            sample.prompt = switch name {
            case "prompt-choice": SamplePrompts.choice
            case "prompt-ability": SamplePrompts.ability
            case "prompt-amount": SamplePrompts.amount
            case "prompt-multi": SamplePrompts.multiAmount
            case "prompt-pile": SamplePrompts.pile
            case "prompt-target": SamplePrompts.target
            case "mulligan": SamplePrompts.mulligan
            default: SamplePrompts.ask
            }
            if name == "mulligan" {
                sample.game?.hand = Array(SampleStates.duel.hand.prefix(7))
            }
        case "victory", "defeat":
            sample.phase = .playing
            sample.game = SampleStates.duel
            var creature = Card(id: "best", name: "Sheoldred, the Apocalypse")
            creature.types = ["Creature"]
            creature.power = "4"
            creature.toughness = "5"
            sample.stats = MatchStats(turns: 11, bestCreature: creature, lifeTaken: 23, eliminated: [])
            sample.result = GameResult(won: name == "victory",
                                       summary: name == "victory" ? "Opponent has lost the game." : "You have lost the game.")
            if UserDefaults.standard.bool(forKey: "samplePod"), var game = sample.game {
                game.players += ["Mila", "Tobias"].map { player in
                    var copy = game.players[1]
                    copy = Player(id: player, name: player, life: 0, libraryCount: 20, handCount: 0, isYou: false,
                                  isActive: false, hasPriority: false, hasLeft: true, isMonarch: false, choosable: false,
                                  manaPool: ManaPool(), counters: [], battlefield: [], graveyard: [], exile: [],
                                  command: copy.command, companion: [])
                    return copy
                }
                sample.game = game
                sample.stats.eliminated = ["Tobias", "Mila"]
            }
        case "waiting-next":
            sample.phase = .playing
            sample.game = SampleStates.duel
            sample.isAwaitingNextGame = true
        case "sideboard":
            sample.phase = .playing
            sample.game = SampleStates.duel
            if let list = shelf.list(PlayerProfile.defaultDeck) {
                let side = ["Duress", "Dismember", "Damnation", "Unlicensed Hearse"]
                    .map { DeckCard(name: $0, set: "", number: "", count: 2) }
                sample.sideboarding = SideboardSession(deckName: list.name, main: list.main.map(\.deckCard), sideboard: side,
                                                       deadline: .now.addingTimeInterval(170),
                                                       previousGame: GameResult(won: false, summary: ""))
            }
        default:
            break
        }
        store.loadShellSample(sample)
    }
    #endif
}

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
    static func open(_ name: String, store: GameStore, router: ShellRouter) {
        let shelf = DeckShelf.shared
        let commanderDeck = shelf.all.first { $0.folder == "Commander" }?.id ?? PlayerProfile.defaultDeck
        var sample = ShellSample()
        sample.tables = SampleLobby.tables
        sample.lobbyChat = SampleLobby.chat(.lobby)
        sample.tableChat = SampleLobby.chat(.table)
        sample.gameChat = SampleLobby.chat(.game)

        switch name {
        case "online":
            router.go(.online)
        case "create":
            router.go(.online)
            router.show(.createTable)
        case "password":
            router.go(.online)
            router.show(.password(SampleLobby.tables[2]))
        case "waiting":
            sample.waitingTable = SampleLobby.waiting
            router.go(.online)
        case "computer":
            router.go(.computer)
        case "decks":
            router.go(.decks(nil))
        case "deck":
            router.go(.decks(nil))
            router.go(.deck(UserDefaults.standard.string(forKey: "sampleDeck") ?? PlayerProfile.defaultDeck))
        case "commander":
            router.go(.decks(nil))
            router.show(.chooseCommander(commanderDeck))
        case "import":
            router.go(.decks(nil))
            router.show(.importDeck)
        case "chat":
            router.openChat(true)
        case "welcome":
            router.show(.welcome)
        case "connection":
            sample.phase = .failed("Couldn’t reach xmage.today. Check the address or your network.")
            router.show(.connection)
        case "primer":
            router.go(.online)
            router.show(.notificationPrimer)
        case "problems":
            router.go(.online)
            sample.deckProblems = [DeckProblem(line: "1 Black Lotus", reason: "Banned in Commander."),
                                   DeckProblem(line: "Deck", reason: "A Commander deck needs exactly 100 cards. This one has 99.")]
        case "settings":
            router.go(.settings(SettingsTab(rawValue: UserDefaults.standard.string(forKey: "settingsTab") ?? "") ?? .player))
        case "stops":
            router.go(.settings(.stops))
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
        case "sideboard", "waiting-next":
            sample.phase = .playing
            sample.game = SampleStates.duel
            if let list = shelf.list(PlayerProfile.defaultDeck) {
                let side = ["Duress", "Dismember", "Damnation", "Unlicensed Hearse"]
                    .map { DeckCard(name: $0, set: "", number: "", count: 2) }
                sample.sideboarding = SideboardSession(deckName: list.name, main: list.lines.map(\.deckCard), sideboard: side,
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

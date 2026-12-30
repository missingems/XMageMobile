import Foundation
import Observation

@Observable
final class GameStore {
    private(set) var phase: ConnectionPhase = .idle {
        didSet {
            guard case .failed = phase else { return }
            isReconnecting = false
            StayAtTable.shared.release()
        }
    }
    private(set) var xmageVersion: String?
    private(set) var username: String?
    private(set) var decks: [String] = []
    private(set) var game: GameState?
    private(set) var prompt: Prompt? {
        didSet {
            guard (prompt == nil) != (oldValue == nil) || waitingSince == nil && prompt == nil else { return }
            waitingSince = prompt == nil ? .now : nil
        }
    }
    private(set) var waitingSince: Date?
    private(set) var skipTarget: SkipTarget?
    private var clockReadAt = Date.now
    private(set) var waitingText: String?
    private(set) var log: [LogLine] = []
    private(set) var banner: String?
    private(set) var matchup: (deck: String, opponent: String)?
    private(set) var tables: [OnlineTable] = []
    private(set) var hasLoadedTables = false
    private(set) var rating: Int?
    private(set) var ratedPlayers: [RatedPlayer] = []
    private(set) var waitingTable: OnlineTable?
    private(set) var isTableOwner = false
    private(set) var isSeating = false
    private(set) var isStartingTable = false
    private(set) var allowsComputer = true
    private(set) var deckTypes: [String] = []
    private(set) var isOnlineMatch = false
    private(set) var gameTypes: [GameType] = [.duel]
    private(set) var isReconnecting = false
    private(set) var lobbyChat: [ChatMessage] = []
    private(set) var tableChat: [ChatMessage] = []
    private(set) var gameChat: [ChatMessage] = []
    private(set) var latestTalk: ChatMessage?
    private(set) var deckProblems: [DeckProblem] = []
    private(set) var mutedPlayers: Set<String> = []
    private(set) var matchStats = MatchStats()
    var stops: TurnStops = .standard {
        didSet {
            guard stops != oldValue else { return }
            send(.setStops(stops))
        }
    }
    @ObservationIgnored var onEvent: ((StoreEvent) -> Void)?
    var result: GameResult?
    private(set) var sideboarding: SideboardSession?
    private(set) var isSubmittingDeck = false
    private(set) var sideboardMessage: String?
    private(set) var isAwaitingNextGame = false
    private var pendingResult: GameResult?
    private var pendingResultTask: Task<Void, Never>?

    var matchSheet: MatchSheet? {
        get {
            if let sideboarding { return .sideboard(sideboarding) }
            if isAwaitingNextGame { return .waitingForNextGame }
            return result.map(MatchSheet.result)
        }
        set {
            if newValue == nil { result = nil }
        }
    }
    private static let joinNotice = "Join Table — "
    var lobbyAlert: String?

    var showsLobbyAlert: Bool {
        get { lobbyAlert != nil }
        set { if !newValue { lobbyAlert = nil } }
    }
    var presentedPrompt: Prompt?
    var lastError: String?

    private var connection: (any BridgeTransport)?
    private var listener: Task<Void, Never>?
    private var bannerTask: Task<Void, Never>?
    private var outgoing: Task<Void, Never>?
    private var pendingLogin: ServerSettings?
    private var lastComputerGame: ComputerGameSetup?
    private var leftTableID: String?
    private var leftGameId: String?
    private var hasLeftGame = false
    private var acceptsTable = false
    private var resumeCheck: Task<Void, Never>?

    var isInGame: Bool { game != nil || phase == .playing || (phase == .startingGame && lastComputerGame != nil) }

    func connect(_ settings: ServerSettings) {
        disconnect()
        phase = .reachingBridge
        pendingLogin = settings
        open(settings)
    }

    private func open(_ settings: ServerSettings) {
        let connection: any BridgeTransport
        if settings.usesMacBridge {
            guard let url = settings.bridgeURL else {
                phase = .failed("That bridge address isn't valid.")
                return
            }
            connection = BridgeConnection(url: url)
        } else {
            guard let samples = Bundle.main.url(forResource: "sample-decks", withExtension: nil) else {
                phase = .failed("The sample decks are missing from this build.")
                return
            }
            let folders = [Bundle.main.url(forResource: "decks", withExtension: nil), samples].compactMap { $0 }
            connection = EmbeddedBridge(decksPath: folders.map { $0.path(percentEncoded: false) }.joined(separator: ":"))
        }
        self.connection = connection
        listener = Task { [weak self] in
            for await event in connection.events() {
                self?.handle(event)
            }
        }
    }

    func disconnect() {
        listener?.cancel()
        listener = nil
        connection?.close()
        connection = nil
        resetGame()
        resetLobby()
        phase = .idle
    }

    func startGame(_ setup: ComputerGameSetup) {
        leaveTable()
        isOnlineMatch = false
        lastComputerGame = setup
        leftGameId = game?.gameId ?? leftGameId
        hasLeftGame = false
        rememberMatch(online: false)
        resetGame()
        phase = .startingGame
        send(.startAIGame(setup))
    }

    var canRematch: Bool { !isOnlineMatch || lastComputerGame != nil }

    func rematch() {
        startGame(lastComputerGame ?? ComputerGameSetup())
    }

    func reconnect() {
        if case .failed = phase {
            guard isInGame, !isReconnecting, let pendingLogin else { return }
            isReconnecting = true
            if connection == nil {
                open(pendingLogin)
            } else {
                send(loginRequest(pendingLogin))
            }
        } else if connection != nil, phase.isConnected {
            isReconnecting = true
            send(.reconnect)
        }
    }

    func say(_ text: String, in channel: ChatChannel) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        send(.chatSend(channel, text: trimmed))
    }

    func watchLobbyChat(_ on: Bool) {
        send(.chatWatch(.lobby, on: on))
    }

    func setMuted(_ player: String, _ muted: Bool) {
        if muted { mutedPlayers.insert(player) } else { mutedPlayers.remove(player) }
    }

    func dismissDeckProblems() {
        deckProblems = []
    }

    func leaveGame() {
        leftGameId = game?.gameId ?? leftGameId
        hasLeftGame = true
        lastComputerGame = nil
        guard connection != nil, phase.isConnected, !isReconnecting else {
            disconnect()
            return
        }
        send(.leaveGame)
        resetGame()
        isOnlineMatch = false
        phase = .lobby
        send(.watchTables(true))
    }

    func createTable(_ setup: TableSetup) {
        guard phase == .lobby else { return }
        prepareSeat()
        if setup.computers > 0, setup.computers == setup.seats - 1, setup.bestOf == 1 {
            lastComputerGame = ComputerGameSetup(deck: setup.deck, gameType: setup.gameType, opponents: setup.computers,
                                                 opponentDecks: setup.computerDecks)
        }
        send(.createTable(setup))
    }

    func submitSideboard(main: [DeckCard], sideboard: [DeckCard]) {
        guard sideboarding != nil, !isSubmittingDeck else { return }
        isSubmittingDeck = true
        sideboardMessage = nil
        send(.submitDeck(main: main, sideboard: sideboard))
    }

    func joinTable(_ table: OnlineTable, deck: DeckChoice, password: String?) {
        guard phase == .lobby else { return }
        prepareSeat()
        if leftTableID == table.id { leftTableID = nil }
        send(.joinTable(id: table.id, deck: deck, password: password))
    }

    func startTable() {
        guard isTableOwner, waitingTable?.isReadyToStart == true, !isStartingTable else { return }
        isStartingTable = true
        send(.startTable)
    }

    private func prepareSeat() {
        leftTableID = waitingTable?.id ?? leftTableID
        lastComputerGame = nil
        waitingTable = nil
        isTableOwner = false
        isStartingTable = false
        lobbyAlert = nil
        isSeating = true
        hasLeftGame = false
        tableChat = []
        rememberMatch(online: true)
    }

    func leaveTable() {
        acceptsTable = false
        guard waitingTable != nil || isSeating else { return }
        send(.leaveTable)
        leftTableID = waitingTable?.id ?? leftTableID
        waitingTable = nil
        isStartingTable = false
        isTableOwner = false
        isSeating = false
    }

    func concede() {
        perform(.concede)
    }

    func perform(_ action: PlayerAction) {
        send(.playerAction(action))
        if action.endsWait(stackIsEmpty: game?.stack.isEmpty ?? true) {
            prompt = nil
            presentedPrompt = nil
        }
    }

    func activate(_ card: Card) {
        guard card.isActionable, prompt != nil else { return }
        respond(.respondUUID(card.id))
    }

    func activateId(_ id: String) {
        guard prompt != nil else { return }
        respond(.respondUUID(id))
    }

    func choosePlayer(_ player: Player) {
        guard player.choosable, prompt != nil else { return }
        respond(.respondUUID(player.id))
    }

    #if DEBUG
    func loadSample(_ state: GameState, prompt: Prompt?) {
        game = state
        self.prompt = prompt
        phase = .playing
    }

    func loadSampleTalk(_ message: ChatMessage) {
        gameChat.append(message)
        latestTalk = message
    }

    func loadSampleResult(_ ended: GameResult) {
        prompt = nil
        result = ended
    }
    #endif

    #if DEBUG
    func loadShellSample(_ sample: ShellSample) {
        phase = sample.phase
        username = sample.username
        tables = sample.tables
        ratedPlayers = sample.ratedPlayers
        hasLoadedTables = true
        waitingTable = sample.waitingTable
        isTableOwner = sample.waitingTable != nil
        gameTypes = sample.gameTypes
        deckTypes = sample.deckTypes
        lobbyChat = sample.lobbyChat
        tableChat = sample.tableChat
        gameChat = sample.gameChat
        deckProblems = sample.deckProblems
        game = sample.game
        matchStats = sample.stats
        prompt = sample.prompt
        presentedPrompt = sample.prompt.flatMap { $0.needsSheet ? $0 : nil }
        sideboarding = sample.sideboarding
        isAwaitingNextGame = sample.isAwaitingNextGame
        result = sample.result
    }
    #endif

    func skip(to phase: TurnPhase, mine: Bool, passesTurn: Bool = false) {
        guard let game, let prompt, prompt.isPriority else { return }
        let target = SkipTarget(mine: mine, phase: phase, fromTurn: game.turn, seenAttackers: game.attackerIds, passesTurn: passesTurn)
        skipTarget = target
        send(.setStops(target.stops(adding: stops)))
        respond(.respondBoolean(false))
    }

    func cancelSkip() {
        guard skipTarget != nil else { return }
        skipTarget = nil
        send(.setStops(stops))
    }

    private func passesWhileSkipping(_ next: Prompt) -> Bool {
        guard let skipTarget, let game else { return false }
        guard skipTarget.answer(to: next, mode: next.mode, in: game) == .pass else {
            cancelSkip()
            return false
        }
        if next.mode == .attack { self.skipTarget?.attackPassedOn = game.turn }
        send(.respondBoolean(false))
        return true
    }

    func clock(for player: Player) -> GameClock? {
        guard let seconds = player.secondsLeft else { return nil }
        let isMine = player.id == game?.me?.id
        guard result == nil else {
            return GameClock(seconds: seconds, buffer: 0, isRunning: false, readAt: clockReadAt)
        }
        let isAsked = isMine && prompt != nil
        let isRunning = isMine ? isAsked || player.timerActive == true : prompt == nil && player.timerActive == true
        return GameClock(seconds: seconds, buffer: player.bufferLeft ?? 0, isRunning: isRunning, readAt: clockReadAt)
    }

    func payMana(_ symbol: String) {
        guard let kind = prompt?.kind, kind == .mana || kind == .xmana else { return }
        respond(.respondManaType(symbol))
    }

    func done() {
        respond(.respondBoolean(false))
    }

    func answer(_ value: Bool) {
        respond(.respondBoolean(value))
    }

    func choose(_ choice: PromptChoice) {
        if prompt?.kind == .ability {
            respond(.respondUUID(choice.id))
        } else {
            respond(.respondString(choice.id))
        }
    }

    func chooseAmount(_ value: Int) {
        respond(.respondInteger(value))
    }

    func chooseAmounts(_ values: [Int]) {
        respond(.respondString(values.map(String.init).joined(separator: " ")))
    }

    func choosePile(_ first: Bool) {
        respond(.respondBoolean(first))
    }

    func special() {
        respond(.respondString("special"))
    }

    func reopenPrompt() {
        if let prompt, prompt.needsSheet {
            presentedPrompt = prompt
        }
    }

    private func respond(_ request: BridgeRequest) {
        prompt = nil
        presentedPrompt = nil
        send(request)
    }

    private func send(_ request: BridgeRequest) {
        guard let connection else { return }
        let previous = outgoing
        outgoing = Task {
            await previous?.value
            do {
                try await connection.send(request)
            } catch {
                lastError = error.localizedDescription
            }
        }
    }

    private func loginRequest(_ login: ServerSettings) -> BridgeRequest {
        let ticket = ResumeTicket.load(for: login)
        return .connect(server: login.serverHost, port: login.serverPort, username: login.username,
                        restoreSessionId: ticket.sessionId, resumeToken: ticket.resumeToken)
    }

    private func rememberMatch(online: Bool) {
        guard let pendingLogin else { return }
        var ticket = ResumeTicket.load(for: pendingLogin)
        ticket.isOnlineMatch = online
        ticket.save()
    }

    private func rememberSession(id: String?, token: String?) {
        guard let pendingLogin else { return }
        var ticket = ResumeTicket.load(for: pendingLogin)
        ticket.sessionId = id ?? ticket.sessionId
        ticket.resumeToken = token ?? ticket.resumeToken
        ticket.save()
    }

    private func expectGame() {
        guard !isAwaitingNextGame, sideboarding == nil, result == nil else { return }
        resumeCheck?.cancel()
        resumeCheck = Task {
            try? await Task.sleep(for: .seconds(17))
            guard !Task.isCancelled else { return }
            endMatch("That game ended while you were away.")
        }
    }

    private func endMatch(_ text: String) {
        clearBetweenGames()
        StayAtTable.shared.release()
        if game == nil {
            phase = .lobby
            lobbyAlert = text
            send(.watchTables(true))
        } else {
            result = GameResult(won: true, summary: text)
        }
    }

    private func abandonStart() {
        lastComputerGame = nil
        phase = .lobby
        send(.watchTables(true))
    }

    private func resetGame() {
        resumeCheck?.cancel()
        cancelSkip()
        game = nil
        prompt = nil
        presentedPrompt = nil
        waitingText = nil
        log = []
        gameChat = []
        latestTalk = nil
        result = nil
        matchup = nil
        matchStats = MatchStats()
        clearBetweenGames()
    }

    private func clearBetweenGames() {
        sideboarding = nil
        isSubmittingDeck = false
        sideboardMessage = nil
        isAwaitingNextGame = false
        pendingResult = nil
        pendingResultTask?.cancel()
        pendingResultTask = nil
    }

    private func resetLobby() {
        tables = []
        hasLoadedTables = false
        rating = nil
        ratedPlayers = []
        isStartingTable = false
        waitingTable = nil
        isTableOwner = false
        isSeating = false
        isOnlineMatch = false
        acceptsTable = false
        allowsComputer = true
        deckTypes = []
        gameTypes = [.duel]
        lobbyChat = []
        tableChat = []
        isReconnecting = false
    }

    private func handle(_ event: BridgeEvent) {
        switch event {
        case let .message(message):
            handle(message)
        case let .closed(reason):
            connection = nil
            listener = nil
            isReconnecting = false
            if phase == .reachingBridge {
                phase = .failed("Couldn't reach the bridge. \(reason ?? "")")
            } else if phase != .idle {
                phase = .failed("The bridge closed the connection.")
            }
        }
    }

    private func isFromLeftGame(_ message: BridgeMessage) -> Bool {
        switch message {
        case let .gameStarted(gameId, _, _):
            guard hasLeftGame else { return false }
            if gameId == leftGameId {
                send(.leaveGame)
                return true
            }
            hasLeftGame = false
            return false
        case .sideboard:
            if hasLeftGame { send(.leaveGame) }
            return hasLeftGame
        case let .game(state):
            return hasLeftGame || (leftGameId != nil && state.gameId == leftGameId)
        case let .prompt(next):
            return hasLeftGame || (leftGameId != nil && next.gameId == leftGameId)
        case .gameEnd:
            return hasLeftGame || game == nil
        case .waiting, .gameOver, .sideboardDone, .sideboardRejected, .matchEnded:
            return hasLeftGame
        default:
            return false
        }
    }

    private func handle(_ message: BridgeMessage) {
        guard !isFromLeftGame(message) else { return }
        switch message {
        case let .hello(version, _, _):
            xmageVersion = version
            game?.stateId = nil
            if let pendingLogin {
                if case .failed = phase {} else { phase = .loggingIn }
                send(loginRequest(pendingLogin))
            }
        case let .decks(names):
            decks = names
        case let .status(state, text, name, computer, types, games, sessionId, token, resumed):
            switch state {
            case "connected":
                username = name
                allowsComputer = computer ?? true
                deckTypes = types
                if !games.isEmpty { gameTypes = games }
                rememberSession(id: sessionId, token: token)
                if isReconnecting {
                    isReconnecting = false
                    if case .failed = phase {
                        phase = .playing
                        expectGame()
                    }
                } else {
                    acceptsTable = resumed
                    phase = .lobby
                    send(.watchTables(true))
                }
                skipTarget = nil
                send(.setStops(stops))
            case "reconnecting":
                isReconnecting = true
            case "error":
                isReconnecting = false
                phase = .failed(text)
                if text.localizedCaseInsensitiveContains("version") {
                    EngineUpdater.shared.check()
                }
            case "disconnected" where phase.isConnected || isReconnecting:
                isReconnecting = false
                phase = .failed(text)
            default:
                break
            }
        case let .tableReady(deck, opponent):
            matchup = (deck, opponent)
        case let .gameStarted(_, _, online):
            resumeCheck?.cancel()
            cancelSkip()
            acceptsTable = false
            let remembered = pendingLogin.flatMap { ResumeTicket.load(for: $0).isOnlineMatch }
            isOnlineMatch = online ?? (waitingTable != nil || isOnlineMatch || remembered == true)
            if isOnlineMatch {
                waitingTable = nil
                isStartingTable = false
                isSeating = false
                result = nil
                prompt = nil
                presentedPrompt = nil
                send(.watchTables(false))
            }
            clearBetweenGames()
            gameChat = []
            matchStats = MatchStats()
            phase = .playing
            onEvent?(.gameStarted)
        case let .tables(list, myRating, players):
            tables = list
            rating = myRating ?? rating
            ratedPlayers = players
            hasLoadedTables = true
        case let .tableWaiting(table, owner):
            if table.id != leftTableID, isSeating || waitingTable != nil || acceptsTable {
                waitingTable = table
                isTableOwner = owner
                isSeating = false
            }
        case let .tableClosed(text):
            acceptsTable = false
            StayAtTable.shared.release()
            if waitingTable != nil {
                waitingTable = nil
                isTableOwner = false
                isStartingTable = false
                lobbyAlert = text
            }
        case let .game(state):
            resumeCheck?.cancel()
            matchStats.record(state, previous: game)
            if prompt == nil, game?.priorityPlayerId != state.priorityPlayerId { waitingSince = .now }
            clockReadAt = .now
            game = state.marking(prompt)
            if skipTarget?.isOver(in: state) == true { cancelSkip() }
            if phase != .playing { phase = .playing }
        case let .prompt(next):
            if passesWhileSkipping(next) { break }
            if prompt == nil, game?.me?.timerActive != true { clockReadAt = .now }
            prompt = next
            game = game?.marking(next)
            waitingText = nil
            presentedPrompt = next.needsSheet ? next : nil
            onEvent?(.prompt(next))
        case let .waiting(text):
            waitingText = text.isEmpty ? nil : text
        case let .log(line):
            log.append(line)
            if log.count > 400 { log.removeFirst(log.count - 400) }
        case let .info(text):
            if text.hasPrefix(Self.joinNotice) {
                let reason = String(text.dropFirst(Self.joinNotice.count))
                if !reason.localizedStandardContains("invalid deck") { lobbyAlert = reason }
            } else {
                showBanner(text)
            }
        case let .error(text):
            isStartingTable = false
            if isSeating || (phase == .lobby && !text.isEmpty) {
                let isExplained = isSeating && (lobbyAlert != nil || !deckProblems.isEmpty)
                isSeating = false
                if !isExplained { lobbyAlert = text }
            } else if phase == .startingGame {
                abandonStart()
                lobbyAlert = text
            } else if phase == .loggingIn {
                phase = .failed(text)
            } else {
                showBanner(text)
            }
        case let .gameOver(text):
            showBanner(text)
        case let .gameEnd(won, info, matchInfo):
            cancelSkip()
            prompt = nil
            presentedPrompt = nil
            let matchContinues = isOnlineMatch && matchInfo.localizedStandardContains("need")
            let showsMatch = isOnlineMatch && !matchInfo.isEmpty
            let ended = GameResult(won: won, summary: showsMatch ? "\(info)\n\(matchInfo)" : info)
            resumeCheck?.cancel()
            if !matchContinues { StayAtTable.shared.release() }
            if matchContinues {
                holdResultForSideboarding(ended)
            } else {
                result = ended
            }
        case let .sideboard(deck, seconds, main, sideboard):
            resumeCheck?.cancel()
            let deadline = Date.now.addingTimeInterval(TimeInterval(seconds))
            if var current = sideboarding, current.holdsSameCards(main: main, sideboard: sideboard) {
                current.deadline = deadline
                sideboarding = current
                isSubmittingDeck = false
                break
            }
            if game == nil, phase == .lobby {
                isOnlineMatch = true
                phase = .playing
                send(.watchTables(false))
            }
            let previous = pendingResult ?? result
            pendingResultTask?.cancel()
            pendingResultTask = nil
            pendingResult = nil
            result = nil
            prompt = nil
            presentedPrompt = nil
            isAwaitingNextGame = false
            isSubmittingDeck = false
            sideboardMessage = nil
            sideboarding = SideboardSession(
                deckName: deck,
                main: main,
                sideboard: sideboard,
                deadline: deadline,
                previousGame: previous)
        case let .sideboardDone(automatic):
            guard sideboarding != nil else { break }
            sideboarding = nil
            isSubmittingDeck = false
            isAwaitingNextGame = true
            if automatic {
                showBanner("Time ran out, so your deck was locked in as it was.")
            }
        case let .sideboardRejected(text):
            isSubmittingDeck = false
            sideboardMessage = text
        case let .matchEnded(text):
            resumeCheck?.cancel()
            endMatch(text)
        case let .chat(line):
            receive(line)
        case let .deckProblems(problems):
            deckProblems = problems
            lobbyAlert = nil
            isSeating = false
            if phase == .startingGame { abandonStart() }
        case .unknown:
            break
        }
    }

    private func receive(_ line: ChatMessage) {
        guard !mutedPlayers.contains(line.user) else { return }
        switch line.channel {
        case .lobby: Self.append(line, to: &lobbyChat)
        case .table: Self.append(line, to: &tableChat)
        case .game: Self.append(line, to: &gameChat)
        }
        guard !line.isSystem else { return }
        if line.channel != .lobby { latestTalk = line }
        onEvent?(.talk(line))
    }

    private static func append(_ line: ChatMessage, to chat: inout [ChatMessage]) {
        chat.append(line)
        if chat.count > 300 { chat.removeFirst(chat.count - 300) }
    }

    private func holdResultForSideboarding(_ ended: GameResult) {
        pendingResult = ended
        pendingResultTask?.cancel()
        pendingResultTask = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, sideboarding == nil, let pendingResult else { return }
            result = pendingResult
            self.pendingResult = nil
        }
    }

    private func showBanner(_ text: String) {
        guard !text.isEmpty else { return }
        banner = text
        bannerTask?.cancel()
        bannerTask = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            banner = nil
        }
    }
}

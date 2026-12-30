#if DEBUG
import Foundation

struct ShellSample {
    var phase = ConnectionPhase.lobby
    var username = "Planeswalker"
    var tables: [OnlineTable] = []
    var ratedPlayers: [RatedPlayer] = []
    var waitingTable: OnlineTable?
    var gameTypes = [GameType.duel, .commander, .commanderDuel]
    var deckTypes = ["Constructed - Freeform Unlimited", "Constructed - Modern", "Constructed - Pauper",
                     "Constructed - Standard", "Variant Magic - Commander", "Variant Magic - Freeform Commander"]
    var lobbyChat: [ChatMessage] = []
    var tableChat: [ChatMessage] = []
    var gameChat: [ChatMessage] = []
    var deckProblems: [DeckProblem] = []
    var game: GameState?
    var stats = MatchStats()
    var prompt: Prompt?
    var sideboarding: SideboardSession?
    var result: GameResult?
    var isAwaitingNextGame = false
}
#endif

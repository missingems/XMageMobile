import Foundation

nonisolated enum Sound: String, CaseIterable, Sendable {
    case cardDraw = "card-draw", cardPick = "card-pick", cardHover = "card-hover", cardPlace = "card-place"
    case creatureLand = "creature-land", creatureLandBig = "creature-land-big", landCoin = "land-coin"
    case tap, untapAll = "untap-all"
    case buttonDown = "button-down", buttonUp = "button-up", buttonPrimary = "button-primary"
    case panelOpen = "panel-open", panelClose = "panel-close"
    case spellCast = "spell-cast", spellWhite = "spell-white", spellBlue = "spell-blue", spellBlack = "spell-black"
    case spellRed = "spell-red", spellGreen = "spell-green", spellResolve = "spell-resolve", spellCounter = "spell-counter"
    case attackSwing = "attack-swing", hit, hitBig = "hit-big", lifeGain = "life-gain", lifeLose = "life-lose"
    case creatureDie = "creature-die", yourTurn = "your-turn", opponentTurn = "opponent-turn", matchFound = "match-found"
    case victory, defeat, chatPop = "chat-pop", errorSoft = "error-soft", timerTick = "timer-tick", shuffle
    case toyBell = "toy-bell", toyCandle = "toy-candle", toySprout = "toy-sprout", toyHourglass = "toy-hourglass"
    case toyCoins = "toy-coins", toyBeetle = "toy-beetle"

    var variants: Int {
        switch self {
        case .cardDraw, .cardHover, .cardPlace, .creatureLand, .landCoin, .tap, .attackSwing, .hit: 3
        default: 1
        }
    }
}

nonisolated enum TableEvent: Equatable, Sendable {
    enum Origin: Equatable, Sendable {
        case hand, stack, graveyard, exile, library, command, created, hidden
    }

    enum Exit: Equatable, Sendable {
        case died, exiled, bounced, shuffled, resolved, vanished
    }

    case renamed(from: String, to: String)
    case drew(String)
    case cast(String, controller: String?)
    case entered(String, owner: String, origin: Origin)
    case left(String, owner: String, exit: Exit)
    case damaged(String, amount: Int)
    case life(String, delta: Int)
    case tapped
    case untapped(Int)
    case attacked([String])
    case blocked
    case turn(mine: Bool, number: Int)
}

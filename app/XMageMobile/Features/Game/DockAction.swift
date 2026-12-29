nonisolated struct DockAction: Equatable, Sendable {
    enum Command: Equatable, Sendable {
        case done
        case answer(Bool)
        case special
        case reopen
        case cancelSkip
        case perform(PlayerAction)
        case none
    }

    enum Tone: Sendable {
        case primary, secondary, danger
    }

    var title: String
    var command: Command
    var tone: Tone = .primary

    var isEnabled: Bool { command != .none }
}

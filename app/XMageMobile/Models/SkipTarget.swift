nonisolated struct SkipTarget: Hashable, Sendable {
    enum Answer: Sendable { case pass, stop }

    let mine: Bool
    let phase: TurnPhase
    let fromTurn: Int
    var seenAttackers: Set<String> = []
    var attackPassedOn: Int?
    var passesTurn = false

    var title: String { mine ? phase.title : "Their \(phase.title)" }

    func stops(adding standard: TurnStops) -> TurnStops {
        var stops = standard
        guard !passesTurn, let step = phase.stop else { return stops }
        if mine { stops.yours.insert(step) } else { stops.theirs.insert(step) }
        return stops
    }

    func isOver(in state: GameState) -> Bool { passesTurn && state.turn > fromTurn }

    func answer(to prompt: Prompt, mode: Prompt.Mode?, in state: GameState) -> Answer {
        guard let now = TurnPhase(step: state.step), state.turn <= fromTurn + 1, state.stack.isEmpty else { return .stop }
        if state.isMyTurn == mine, now >= phase { return .stop }
        if state.turn > fromTurn, state.isMyTurn != mine { return .stop }
        if !state.isMyTurn, !state.attackerIds.isSubset(of: seenAttackers) { return .stop }
        if mode == .attack, attackPassedOn == state.turn { return .stop }
        guard prompt.kind == .select else { return .stop }
        return prompt.isPriority || mode == .priority || mode == .attack ? .pass : .stop
    }
}

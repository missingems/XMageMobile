nonisolated enum PromptPhrase {
    static func line(prompt: Prompt?, mode: Prompt.Mode?, state: GameState, waiting: String?) -> String? {
        let step = state.step.flatMap(GameStep.init(rawValue:))
        guard let prompt else {
            if let waiting { return waiting }
            let name = state.player(withId: state.priorityPlayerId)?.name
            return name.map { "Waiting for \($0)…" }
        }
        if mode == .attack { return "Tap or drag creatures to attack" }
        if mode == .block { return "Drag a blocker onto an attacker" }
        if mode == .priority {
            if let top = state.stack.first {
                return "\(top.name) is waiting · Respond or resolve"
            }
            if state.hand.contains(where: \.playable) {
                return state.isMyTurn ? "Your \(step?.phrase ?? "turn") · Play a glowing card" : "Their \(step?.phrase ?? "turn") · You can respond"
            }
            return state.isMyTurn ? "Your \(step?.phrase ?? "turn")" : "Their \(step?.phrase ?? "turn")"
        }
        switch prompt.kind {
        case .target:
            let offered = Set(prompt.targetIds ?? [])
            let players = state.players.filter { offered.contains($0.id) }
            if !players.isEmpty, players.count == offered.count { return "\(prompt.message) · Tap a glowing player" }
            return "\(prompt.message) · Tap a blue glow"
        case .mana, .xmana: return "\(prompt.message) · Tap your lands"
        default: return prompt.message.isEmpty ? nil : prompt.message
        }
    }
}

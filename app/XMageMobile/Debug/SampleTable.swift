#if DEBUG
enum SampleTable: String {
    case duel, busy, commander4, commander3, clash, crammed, attack, block, stack, empty

    var prompt: Prompt {
        switch self {
        case .attack:
            var prompt = Prompt(kind: .select, message: "Select attackers")
            prompt.mode = .attack
            prompt.specialLabel = "All attack"
            return prompt
        case .block, .clash:
            var prompt = Prompt(kind: .select, message: "Select blockers")
            prompt.mode = .block
            return prompt
        case .stack:
            var prompt = Prompt(kind: .select, message: "Play instants and activated abilities.")
            prompt.mode = .priority
            return prompt
        default:
            var prompt = Prompt(kind: .select, message: "Play spells and abilities.")
            prompt.mode = .priority
            return prompt
        }
    }

    var talk: ChatMessage? {
        switch self {
        case .duel: ChatMessage(channel: .game, user: "Mila", text: "Nice topdeck!")
        case .commander4: ChatMessage(channel: .game, user: "Bram", text: "Deal? I won’t attack you.")
        default: nil
        }
    }

    var state: GameState {
        switch self {
        case .duel: SampleStates.duel
        case .busy: SampleStates.busy
        case .commander4: SampleStates.commander(opponents: 3)
        case .commander3: SampleStates.commander(opponents: 2)
        case .clash: SampleStates.clash
        case .crammed: SampleStates.crammed
        case .attack: SampleStates.attack
        case .block: SampleStates.block
        case .stack: SampleStates.stacked
        case .empty: SampleStates.empty
        }
    }
}
#endif

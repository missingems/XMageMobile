import Foundation

nonisolated struct PortalOrb: Equatable, Sendable {
    enum Tone: Equatable, Sendable {
        case blue, amber, quiet
    }

    enum Tap: Equatable, Sendable {
        case none, openFan, cancelSkip
        case run(DockAction.Command)
    }

    var word = ""
    var tone = Tone.quiet
    var tap = Tap.none
    var sides: [DockAction] = []
    var isThinking = false
    var phase: TurnPhase?

    static func make(prompt: Prompt?, mode: Prompt.Mode?, state: GameState, skip: SkipTarget?, isThinking: Bool,
                     isFanned: Bool, previous: PortalOrb) -> PortalOrb {
        let phase = TurnPhase(step: state.step)
        if let skip {
            return PortalOrb(word: "To \(skip.title)", tone: .blue, tap: .cancelSkip, isThinking: isThinking, phase: phase)
        }
        guard let prompt else {
            if isThinking {
                return PortalOrb(word: "Thinking", tone: .blue, isThinking: true, phase: phase)
            }
            var held = previous
            held.tap = .none
            held.sides = []
            held.phase = phase
            if held.word.isEmpty { held.word = "Waiting" }
            return held
        }
        let actions = DockActions.make(prompt: prompt, mode: mode, state: state)
        let primary = actions.primary
        var orb = PortalOrb(word: primary.title, tone: .blue, tap: primary.isEnabled ? .run(primary.command) : .none, phase: phase)
        orb.sides = actions.secondary.filter {
            $0.command != .perform(.passUntilNextTurn) && $0.command != .perform(.passUntilMyNextTurn)
        }
        if prompt.kind == .mana {
            orb.sides.append(DockAction(title: "Undo", command: .perform(.undo), tone: .secondary))
        }
        if !primary.isEnabled { orb.tone = .quiet }
        let mine = Set(state.me?.battlefield.filter(\.isCreature).map(\.id) ?? [])
        if mode == .attack, !state.attackerIds.isDisjoint(with: mine) { orb.tone = .amber }
        if mode == .block, !state.blockerIds.isDisjoint(with: mine) { orb.tone = .amber }
        if mode == .priority, prompt.isPriority, state.stack.isEmpty, let phase {
            if !isFanned {
                orb.word = (state.isMyTurn ? "" : "Their ") + phase.title
                orb.tap = .openFan
            }
        }
        return orb
    }
}

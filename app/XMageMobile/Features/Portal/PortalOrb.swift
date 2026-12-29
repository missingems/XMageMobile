import Foundation

nonisolated struct PortalOrb: Equatable, Sendable {
    enum Tap: Equatable, Sendable {
        case none, openFan, closeFan
    }

    var word = "Waiting"
    var tap = Tap.none
    var isLive = false
    var isThinking = false
    var phase: TurnPhase?
    var action: DockAction?
    var isAmber = false
    var isHeld = false
    var sides: [DockAction] = []

    static func make(prompt: Prompt?, mode: Prompt.Mode?, state: GameState, skip: SkipTarget?, isThinking: Bool,
                     isFanned: Bool, previous: PortalOrb) -> PortalOrb {
        let phase = TurnPhase(step: state.step)
        var orb = PortalOrb(isLive: prompt != nil || skip != nil, isThinking: isThinking && prompt == nil, phase: phase)
        if let phase { orb.word = (state.isMyTurn ? "" : "Their ") + phase.title }
        if orb.isThinking { orb.word = "Thinking" }
        if let skip {
            orb.action = DockAction(title: "To \(skip.title)", command: .cancelSkip, tone: .secondary)
            return orb
        }
        guard let prompt else {
            if !isThinking {
                orb.action = previous.action
                orb.isAmber = previous.isAmber
                orb.isHeld = true
            }
            return orb
        }
        let actions = DockActions.make(prompt: prompt, mode: mode, state: state)
        if actions.primary.isEnabled { orb.action = actions.primary }
        orb.sides = actions.secondary.filter {
            $0.command != .perform(.passUntilNextTurn) && $0.command != .perform(.passUntilMyNextTurn)
        }
        if prompt.kind == .mana {
            orb.sides.append(DockAction(title: "Undo", command: .perform(.undo), tone: .secondary))
        }
        let mine = Set(state.me?.battlefield.filter(\.isCreature).map(\.id) ?? [])
        orb.isAmber = mode == .attack && !state.attackerIds.isDisjoint(with: mine) || mode == .block && !state.blockerIds.isDisjoint(with: mine)
        if mode == .priority, prompt.isPriority, state.stack.isEmpty, phase != nil {
            orb.tap = isFanned ? .closeFan : .openFan
        }
        return orb
    }
}

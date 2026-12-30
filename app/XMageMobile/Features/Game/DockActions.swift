nonisolated struct DockActions: Equatable, Sendable {
    var primary: DockAction
    var secondary: [DockAction]

    static func make(prompt: Prompt?, mode: Prompt.Mode?, state: GameState) -> DockActions {
        let skip = DockAction(title: state.isMyTurn ? "Pass Turn" : "To My Turn",
                              command: .perform(state.isMyTurn ? .passUntilNextTurn : .passUntilMyNextTurn), tone: .secondary)
        guard let prompt else {
            return DockActions(primary: DockAction(title: "Waiting", command: .none), secondary: [skip])
        }
        var secondary: [DockAction] = []
        if let special = prompt.specialLabel {
            secondary.append(DockAction(title: special.localizedCaseInsensitiveCompare("All attack") == .orderedSame ? "All Attack" : special, command: .special, tone: .secondary))
        }
        let primary: DockAction
        switch prompt.kind {
        case .select:
            let myCreatures = Set(state.me?.battlefield.filter(\.isCreature).map(\.id) ?? [])
            switch mode {
            case .attack:
                let count = state.attackerIds.intersection(myCreatures).count
                primary = DockAction(title: count > 0 ? "\(count) Attacker\(count == 1 ? "" : "s")" : "No Attacks", command: .done)
            case .block:
                let count = state.blockerIds.intersection(myCreatures).count
                primary = DockAction(title: count > 0 ? "\(count) Blocker\(count == 1 ? "" : "s")" : "No Blocks", command: .done)
            case .priority:
                let lateStep = state.step == GameStep.POSTCOMBAT_MAIN.rawValue || state.step == GameStep.END_TURN.rawValue
                let title = !state.stack.isEmpty ? "Resolve" : state.isMyTurn && lateStep ? "Pass Turn" : "Next"
                primary = DockAction(title: title, command: .done)
                if !(title == "Pass Turn") { secondary.append(skip) }
            default:
                primary = DockAction(title: prompt.doneLabel ?? "Done", command: .done)
            }
        case .target:
            if prompt.needsSheet {
                primary = DockAction(title: "Choose…", command: .reopen)
            } else if prompt.required != true {
                primary = DockAction(title: "Done", command: .done)
            } else {
                primary = DockAction(title: "Pick a Target", command: .none)
            }
        case .ask:
            primary = DockAction(title: prompt.yesLabel ?? "Yes", command: .answer(true))
            secondary.append(DockAction(title: prompt.noLabel ?? "No", command: .answer(false), tone: .secondary))
        case .mana:
            primary = DockAction(title: "Pay Mana", command: .none)
            secondary.append(DockAction(title: "Cancel", command: .done, tone: .danger))
        case .xmana:
            primary = DockAction(title: "Done", command: .answer(true))
            secondary.append(DockAction(title: "Cancel", command: .answer(false), tone: .danger))
        case .choice, .ability, .amount, .multiAmount, .pile:
            primary = DockAction(title: "Choose…", command: .reopen)
        case .unknown:
            primary = DockAction(title: "OK", command: .done)
        }
        return DockActions(primary: primary, secondary: Array(secondary.prefix(2)))
    }
}

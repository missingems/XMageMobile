nonisolated enum GameDiff {
    static func events(from old: GameState, to new: GameState) -> [TableEvent] {
        var events: [TableEvent] = []
        var renamed: [String: String] = [:]
        let oldHand = Set(old.hand.map(\.id))
        let newHand = Set(new.hand.map(\.id))
        let oldStack = Set(old.stack.map(\.id))
        let newStack = Set(new.stack.map(\.id))
        let oldField = field(old)
        let newField = field(new)

        for card in new.stack where !oldStack.contains(card.id) {
            var origin = card.id
            if let source = card.sourceId, source != card.id, oldHand.contains(source), !newHand.contains(source), !card.isAbility {
                events.append(.renamed(from: source, to: card.id))
                renamed[source] = card.id
                origin = source
            }
            _ = origin
            events.append(.cast(card.id, controller: card.controllerId))
        }

        for spell in old.stack where !newStack.contains(spell.id) {
            let arrived = newField.first { id, entry in
                oldField[id] == nil && (id == spell.id || id == spell.sourceId || (entry.card.name == spell.name && entry.owner == spell.controllerId))
            }
            if let arrived, !spell.isAbility, arrived.key != spell.id, renamed[spell.id] == nil {
                events.append(.renamed(from: spell.id, to: arrived.key))
                renamed[spell.id] = arrived.key
            }
        }

        let cameFromStack = Set(renamed.values).union(oldStack)
        for player in new.players {
            let before = old.players.first { $0.id == player.id }
            for card in player.battlefield where oldField[card.id] == nil {
                let origin: TableEvent.Origin
                if cameFromStack.contains(card.id) {
                    origin = .stack
                } else if oldHand.contains(card.id) {
                    origin = .hand
                } else if before?.graveyard.contains(where: { $0.id == card.id }) == true {
                    origin = .graveyard
                } else if before?.exile.contains(where: { $0.id == card.id }) == true {
                    origin = .exile
                } else if card.isToken {
                    origin = .created
                } else if before?.command.contains(where: { $0.id == card.id }) == true {
                    origin = .command
                } else {
                    origin = .hidden
                }
                events.append(.entered(card.id, owner: player.id, origin: origin))
            }
        }

        for (id, entry) in oldField where newField[id] == nil {
            let exit: TableEvent.Exit
            if newHand.contains(id) || newStack.contains(id) {
                exit = .bounced
            } else if new.players.contains(where: { $0.graveyard.contains { $0.id == id } }) {
                exit = .died
            } else if new.players.contains(where: { $0.exile.contains { $0.id == id } }) {
                exit = .exiled
            } else if entry.card.isToken {
                exit = .died
            } else if let owner = new.players.first(where: { $0.id == entry.owner }), owner.libraryCount > (old.players.first { $0.id == entry.owner }?.libraryCount ?? owner.libraryCount) {
                exit = .shuffled
            } else {
                exit = .vanished
            }
            events.append(.left(id, owner: entry.owner, exit: exit))
        }

        for card in new.hand where !oldHand.contains(card.id) && oldField[card.id] == nil {
            events.append(.drew(card.id))
        }

        var tapped = false
        var untapped = 0
        for (id, entry) in newField {
            guard let previous = oldField[id] else { continue }
            if !previous.card.isTapped, entry.card.isTapped { tapped = true }
            if previous.card.isTapped, !entry.card.isTapped { untapped += 1 }
            let dealt = (entry.card.damage ?? 0) - (previous.card.damage ?? 0)
            if dealt > 0 { events.append(.damaged(id, amount: dealt)) }
        }
        if tapped { events.append(.tapped) }
        if untapped > 0 { events.append(.untapped(untapped)) }

        for player in new.players {
            guard let before = old.players.first(where: { $0.id == player.id }), before.life != player.life else { continue }
            events.append(.life(player.id, delta: player.life - before.life))
        }

        let attackers = new.attackerIds.subtracting(old.attackerIds)
        if !attackers.isEmpty { events.append(.attacked(attackers.sorted())) }
        if !new.blockerIds.subtracting(old.blockerIds).isEmpty { events.append(.blocked) }
        if new.turn != old.turn || new.activePlayerId != old.activePlayerId {
            events.append(.turn(mine: new.isMyTurn, number: new.turn))
        }
        return events
    }

    private static func field(_ state: GameState) -> [String: (card: Card, owner: String)] {
        var found: [String: (card: Card, owner: String)] = [:]
        for player in state.players {
            for card in player.battlefield {
                found[card.id] = (card, player.id)
            }
        }
        return found
    }
}

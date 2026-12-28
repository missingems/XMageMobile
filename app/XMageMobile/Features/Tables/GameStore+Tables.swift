extension GameStore {
    func tables(with draft: TableDraft?) -> [OnlineTable] {
        var list = tables
        if let waitingTable {
            list.removeAll { $0.id == waitingTable.id }
            list.insert(waitingTable, at: 0)
        }
        if let draft { list.insert(draft.table(owner: username ?? PlayerProfile.name), at: 0) }
        return list
    }

    func gameType(for format: String, seats: Int) -> GameType {
        let fitting = gameTypes.filter { ($0.minPlayers...max($0.minPlayers, $0.maxPlayers)).contains(seats) }
        if FormatRules.isCommander(format) {
            let name = OnlineTable.formatName(format)
            let special = ["Freeform Unlimited", "Freeform", "Brawl", "Oathbreaker", "Tiny Leaders", "Penny Dreadful"].first(where: name.hasPrefix)
            let family = fitting.filter(\.commander)
            if let special, let match = family.first(where: { $0.name.hasPrefix(special) }) { return match }
            return family.first { $0.name.hasPrefix("Commander") } ?? family.first ?? (seats > 2 ? .commander : .commanderDuel)
        }
        let name = seats > 2 ? "Free For All" : GameType.duel.name
        return fitting.first { $0.name == name } ?? .duel
    }

    func seatLimits(for format: String) -> ClosedRange<Int> {
        let sizes = (2...4).filter { seats in
            let type = gameType(for: format, seats: seats)
            return type.commander == FormatRules.isCommander(format) && type.minPlayers <= seats && seats <= type.maxPlayers
        }
        guard let low = sizes.first, let high = sizes.last else { return 2...2 }
        return low...high
    }

    var pinnedFormats: [String] {
        FormatRules.pinned.filter { deckTypes.isEmpty || deckTypes.contains($0) }
    }

    func sidebarFormats(_ open: [OnlineTable]) -> [String] {
        let others = Set(open.map(\.deckType)).subtracting(pinnedFormats)
        return pinnedFormats + others.sorted { OnlineTable.formatName($0) < OnlineTable.formatName($1) }
    }
}

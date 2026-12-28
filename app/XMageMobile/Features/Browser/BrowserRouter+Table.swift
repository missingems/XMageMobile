extension BrowserRouter {
    func live(in store: GameStore) -> OnlineTable? {
        store.tables(with: draft).first { $0.id == tableID }
    }

    func current(in store: GameStore) -> OnlineTable? {
        guard let tableID else { return nil }
        return live(in: store) ?? (lastSeen?.id == tableID ? lastSeen : nil)
    }

    func shown(in store: GameStore) -> [OnlineTable] {
        let all = store.tables(with: draft)
        return switch place {
        case let .format(type): all.filter { $0.deckType == type }
        case .yourTable: all.filter { $0.id == store.waitingTable?.id }
        default: all
        }
    }
}

import Observation

@Observable
final class BrowserRouter {
    var place: Place? = .allTables {
        didSet {
            guard place != oldValue else { return }
            tableID = nil
            folder = nil
            settingsTab = nil
        }
    }
    var tableID: String? {
        didSet {
            guard tableID != oldValue else { return }
            deckID = nil
            showsTableChat = false
        }
    }
    var deckID: String?
    var showsTableChat = false
    var openChat: ChatChannel? {
        get { showsTableChat ? .table : nil }
        set { showsTableChat = newValue != nil }
    }
    var folder: String? {
        didSet { if folder != oldValue { shelfDeckID = nil } }
    }
    var shelfDeckID: String?
    var settingsTab: SettingsTab?
    var draft: TableDraft?
    var sheet: BrowserSheet?
    private(set) var lastSeen: OnlineTable?

    func columns(seatedAt seat: String?) -> [BrowserColumn] {
        switch place ?? .allTables {
        case .allTables, .yourTable, .format:
            guard let tableID else { return [.tables] }
            let isSeated = tableID == seat
            var columns: [BrowserColumn] = [.tables]
            if !isSeated || deckID != nil { columns.append(.chooseDeck) }
            if isSeated || deckID != nil { columns.append(.players) }
            if isSeated, showsTableChat { columns.append(.chat(.table)) }
            return columns
        case .ranking: return [.ranking]
        case .chat: return [.chat(.lobby)]
        case .decks:
            return [.folders] + (folder.map { [.folder($0)] } ?? []) + (shelfDeckID.map { [.deck($0)] } ?? [])
        case .settings:
            return [.settings] + (settingsTab.map { [.setting($0)] } ?? [])
        }
    }

    func trim(to count: Int, seatedAt seat: String?) {
        while true {
            let columns = columns(seatedAt: seat)
            guard columns.count > max(1, count), let last = columns.last else { return }
            switch last {
            case .chat: showsTableChat = false
            case .players where tableID != seat: deckID = nil
            case .players, .chooseDeck: tableID = nil
            case .deck: shelfDeckID = nil
            case .folder: folder = nil
            case .setting: settingsTab = nil
            case .tables, .ranking, .folders, .settings: return
            }
        }
    }

    func open(_ draft: TableDraft) {
        self.draft = draft
        if place?.showsTables != true || place == .yourTable { place = .allTables }
        if case let .format(type) = place, type != draft.format { place = .allTables }
        tableID = TableDraft.id
        sheet = nil
    }

    func seated(at table: OnlineTable) {
        let deck = tableID == table.id || tableID == TableDraft.id ? deckID : nil
        if place?.showsTables != true { place = .yourTable }
        tableID = table.id
        deckID = deck
        draft = nil
        sheet = nil
        lastSeen = table
    }

    func left(_ id: String) {
        guard tableID == id else { return }
        if place == .yourTable { place = .allTables }
        tableID = nil
    }

    func saw(_ table: OnlineTable?) {
        if let table { lastSeen = table }
    }

    func home() {
        place = .allTables
        tableID = nil
        sheet = nil
    }
}

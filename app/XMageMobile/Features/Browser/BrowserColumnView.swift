import SwiftUI

struct BrowserColumnView: View {
    let column: BrowserColumn

    @Environment(BrowserRouter.self) private var router

    var body: some View {
        switch column {
        case .tables: TablesColumn()
        case .chooseDeck: ChooseDeckColumn()
        case .players: PlayersColumn()
        case let .chat(channel): ChatColumn(channel: channel)
        case .ranking: RankingColumn()
        case .folders: FoldersColumn()
        case let .folder(name): FolderColumn(name: name)
        case let .deck(id): DeckColumn(id: id).id(id)
        case .settings: SettingsColumn()
        case let .setting(tab): SettingColumn(tab: tab).id(tab)
        }
    }
}

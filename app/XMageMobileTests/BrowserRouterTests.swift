import Testing
@testable import XMage

@MainActor
struct BrowserRouterTests {
    private var table: OnlineTable { TableDraft(format: "Constructed - Modern").table(owner: "Mila") }

    @Test func columnsFollowTheChoices() {
        let router = BrowserRouter()
        #expect(router.columns(seatedAt: nil) == [.tables])
        router.tableID = "1"
        #expect(router.columns(seatedAt: nil) == [.tables, .chooseDeck])
        router.deckID = "deck"
        #expect(router.columns(seatedAt: nil) == [.tables, .chooseDeck, .players])
        router.tableID = "2"
        #expect(router.deckID == nil)
    }

    @Test func goingBackRemovesOnePage() {
        let router = BrowserRouter()
        router.tableID = "1"
        router.deckID = "deck"
        router.trim(to: 2, seatedAt: nil)
        #expect(router.columns(seatedAt: nil) == [.tables, .chooseDeck])
        router.trim(to: 1, seatedAt: nil)
        #expect(router.columns(seatedAt: nil) == [.tables])
    }

    @Test func sittingDownKeepsTheDeck() {
        let router = BrowserRouter()
        router.open(TableDraft(format: "Constructed - Modern"))
        router.deckID = "deck"
        router.seated(at: table)
        #expect(router.draft == nil)
        #expect(router.deckID == "deck")
        #expect(router.columns(seatedAt: table.id) == [.tables, .chooseDeck, .players])
    }

    @Test func comingBackToATableShowsPlayers() {
        let router = BrowserRouter()
        router.place = .settings
        router.seated(at: table)
        #expect(router.place == .yourTable)
        #expect(router.columns(seatedAt: table.id) == [.tables, .players])
        router.left(table.id)
        #expect(router.columns(seatedAt: nil) == [.tables])
    }
}

import Foundation
import Testing
@testable import XMage

struct TableClockTests {
    private func table(_ info: String) -> OnlineTable {
        OnlineTable(id: "1", name: "", owner: "Mila", ownerRating: nil, gameType: "", deckType: "", state: "WAITING", info: info,
                    passworded: false, rated: true, skill: nil, createdAt: 0, freeSeats: 1, seats: [])
    }

    @Test func readsTheLimitFromTheServersText() {
        #expect(table("Wins: 1, Time: 30m").minutes == 30)
        #expect(table("Wins: 2, Time: 25m (+10s)").minutes == 25)
        #expect(table("Wins: 2, Time: 25m (+10s)").bestOf == 3)
        #expect(table("Wins: 1").minutes == nil)
    }

    @Test func draftsShowTheirOwnClockAndRank() {
        var draft = TableDraft(format: "Constructed - Modern")
        draft.isRanked = true
        draft.bestOf = 3
        #expect(draft.table(owner: "Mila").minutes == TableDraft.standardMinutes)
        #expect(draft.table(owner: "Mila").bestOf == 3)
        #expect(draft.table(owner: "Mila").rated)
    }

    @Test func onlyTwoPeopleCanPlayRanked() {
        var draft = TableDraft(format: "Constructed - Modern")
        draft.isRanked = true
        draft.computers = 1
        #expect(!draft.countsForRanking)
        draft.computers = 0
        draft.seats = 4
        #expect(!draft.countsForRanking)
    }

    @Test func setupSendsMinutesOnlyWhenThereIsALimit() {
        #expect(TableSetup().fields["minutes"] == nil)
        #expect(TableSetup(rated: true, minutes: 30).fields["minutes"] as? Int == 30)
        #expect(TableSetup(rated: true, minutes: 30).fields["rated"] as? Bool == true)
    }
}

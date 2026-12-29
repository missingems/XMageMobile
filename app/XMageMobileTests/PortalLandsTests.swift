import CoreGraphics
import Testing
@testable import XMage

struct PortalLandsTests {
    private func land(_ id: String, _ name: String, tapped: Bool = false) -> Card {
        Fixtures.card(id, ["Land"], tapped: tapped, name: name)
    }

    @Test func keepsOneStackPerNameWhenSomeAreTapped() {
        let lands = [land("1", "Swamp", tapped: true), land("2", "Swamp"), land("3", "Swamp"), land("4", "Plains")]
        let items = PortalLands.items(lands, outline: { _ in nil }, hosts: [])
        #expect(items.map(\.total) == [3, 1])
        #expect(items.map(\.ready) == [2, 1])
        #expect(items[0].cardIds == ["2", "3", "1"])
        #expect(items[0].mana == [.black])
        #expect(items[1].mana == [.white])
    }

    @Test(arguments: [
        ("Terramorphic Expanse", "{T}, Sacrifice {this}: Search your library for a basic land card, put it onto the battlefield tapped, then shuffle.", []),
        ("Woodland Cemetery", "{T}: Add {B} or {G}.", [PortalMana.black, .green]),
        ("Command Tower", "{T}: Add one mana of any color in your commander's color identity.", [.any]),
        ("Forest", "{T}: Add {B}.", [.black, .green]),
        ("Plains", "{T}: Add {W}.", [.white]),
        ("Wastes", "{T}: Add {C}.", [.colorless]),
        ("Sunken Ruins", "{U/B}, {T}: Add {U}{U}, {U}{B}, or {B}{B}.", [.blue, .black]),
    ])
    func showsOnlyTheManaALandMakes(name: String, rule: String, kinds: [PortalMana]) {
        var card = land("1", name)
        card.rules = [rule]
        #expect(PortalMana.kinds(of: card) == kinds)
    }

    @Test func lightsOnlyLandsThatCanPayTheCost() {
        #expect(!PortalMana.pays([.green], cost: "Pay {B}{B}"))
        #expect(PortalMana.pays([.green], cost: "Pay {1}{B}"))
        #expect(PortalMana.pays([.green], cost: "Pay {B/G}"))
        #expect(PortalMana.pays([.any], cost: "Pay {B}"))
        #expect(PortalMana.pays([.green], cost: "Pay {2/B}"))
        #expect(!PortalMana.pays([], cost: "Pay {1}"))
        #expect(!PortalMana.pays([.any], cost: "Pay {C}"))
        #expect(PortalMana.pays([.colorless], cost: "Pay {C}"))
    }

    @Test func theSameLandOnEachSideKeepsItsOwnName() {
        let mine = PortalLands.items([land("1", "Forest")], outline: { _ in nil }, hosts: [])
        let theirs = PortalLands.items([land("2", "Forest")], mine: false, outline: { _ in nil }, hosts: [])
        #expect(mine[0].id != theirs[0].id)
    }

    @Test func setsApartALandWithSomethingAttached() {
        let lands = [land("1", "Swamp"), land("2", "Swamp")]
        #expect(PortalLands.items(lands, outline: { _ in nil }, hosts: ["2"]).map(\.total) == [1, 1])
    }

    @Test func mergesByNameWhenThereAreMoreGroupsThanSlots() {
        let names = ["Plains", "Island", "Swamp", "Mountain", "Forest", "Wastes"]
        let lands = names.enumerated().flatMap { index, name in [land("a\(index)", name), land("b\(index)", name, tapped: true)] }
        let items = PortalLands.items(lands, outline: { _ in nil }, hosts: Set(names.indices.map { "b\($0)" }))
        #expect(items.count == 6)
        #expect(items.allSatisfy { $0.total == 2 && $0.ready == 1 && $0.cardIds.first?.hasPrefix("a") == true })
    }

    @Test(arguments: 1...6, [false, true])
    func columnsStayClearOfEachOther(count: Int, mine: Bool) {
        let column = PortalLands.column(count: count, mine: mine)
        #expect(column.ups.count == count)
        #expect(zip(column.ups, column.ups.dropFirst()).allSatisfy { $0 - $1 >= 58 })
        let room: ClosedRange<CGFloat> = mine ? -250...100 : 160...470
        #expect(column.ups.allSatisfy(room.contains))
    }
}

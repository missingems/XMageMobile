import CoreGraphics
import Testing
@testable import XMage

struct TableLayoutTests {
    @Test(arguments: [0, 1, 7, 20, 30], [1, 2, 3])
    func everyPermanentGetsAPlaceOnTheTable(count: Int, opponents: Int) {
        var players = [Fixtures.player("me", you: true, battlefield: Fixtures.crowd("me", count))]
        for index in 0..<opponents {
            players.append(Fixtures.player("o\(index)", battlefield: Fixtures.crowd("o\(index)-", count)))
        }
        for viewport in Fixtures.viewports {
            let layout = TableLayout.make(LayoutInput(state: Fixtures.state(players), viewport: viewport))
            for player in players {
                for card in player.battlefield {
                    let placement = layout.pieces[.card(card.id)]
                    #expect(placement != nil)
                    guard let placement else { continue }
                    #expect(placement.scale > 0.15)
                    #expect(abs(placement.position.x) < 5 && abs(placement.position.z) < 3.4)
                    let point = layout.camera.project(placement.position)
                    #expect(point.x > 0 && point.x < viewport.width && point.y > 0 && point.y < viewport.height)
                }
            }
        }
    }

    @Test func cameraKeepsTheFarEdgeBelowThePortraits() {
        for viewport in Fixtures.viewports {
            let layout = TableLayout.make(LayoutInput(state: Fixtures.state([Fixtures.player("me", you: true), Fixtures.player("o")]), viewport: viewport))
            let far = layout.camera.project([0, 0, TableLayout.farEdge])
            let near = layout.camera.project([0, 0, TableLayout.nearEdge])
            #expect(far.y >= ScreenMetrics(viewport: viewport).topBand - 2)
            #expect(near.y <= viewport.height - ScreenMetrics(viewport: viewport).handPeek + 2)
            #expect(layout.camera.project([TableLayout.halfWidth, 0, TableLayout.nearEdge]).x <= viewport.width)
        }
    }

    @Test func projectionAndGroundRayAgree() {
        let layout = TableLayout.make(LayoutInput(state: Fixtures.state([Fixtures.player("me", you: true)]), viewport: Fixtures.cover))
        let point = SIMD3<Float>(1.3, 0, -0.7)
        let ground = layout.camera.ground(at: layout.camera.project(point))
        #expect(ground != nil)
        #expect(abs((ground?.x ?? 0) - point.x) < 0.01 && abs((ground?.z ?? 0) - point.z) < 0.01)
    }

    @Test func tappedAndUntappedLandsStackApart() {
        let lands = [Fixtures.card("a", ["Land"], name: "Swamp"), Fixtures.card("b", ["Land"], tapped: true, name: "Swamp"),
                     Fixtures.card("c", ["Land"], name: "Swamp"), Fixtures.card("d", ["Land"], name: "Island")]
        let groups = LandStacks.group(lands).map { $0.map(\.id) }
        #expect(groups == [["a", "c"], ["b"], ["d"]])
        let layout = TableLayout.make(LayoutInput(state: Fixtures.state([Fixtures.player("me", you: true, battlefield: lands)]), viewport: Fixtures.cover))
        #expect(layout.pieces[.card("c")]?.stackCount == 2)
        #expect(layout.pieces[.card("a")]?.stackCount == nil)
        #expect(layout.pieces[.card("b")]?.stackCount == nil)
    }

    @Test func touchingAPieceFindsThatPiece() {
        let cards = [Fixtures.card("x", ["Creature"]), Fixtures.card("y", ["Creature"]), Fixtures.card("z", ["Artifact"])]
        for viewport in Fixtures.viewports {
            let layout = TableLayout.make(LayoutInput(state: Fixtures.state([Fixtures.player("me", you: true, battlefield: cards)]), viewport: viewport))
            for card in cards {
                let placement = layout.pieces[.card(card.id)]!
                let hit = TableHitTest.piece(at: layout.camera.project(placement.position), in: layout)
                #expect(hit == .card(card.id))
            }
        }
    }

    @Test(arguments: [1, 6, 10, 18])
    func handCardsStayBetweenPortraitAndButtons(count: Int) {
        for viewport in Fixtures.viewports {
            let metrics = ScreenMetrics(viewport: viewport)
            let slots = HandLayout.slots(count: count, metrics: metrics)
            #expect(slots.count == count)
            #expect(slots.first!.center.x - slots.first!.width / 2 >= metrics.handRegion.lowerBound - 1)
            #expect(slots.last!.center.x + slots.last!.width / 2 <= metrics.handRegion.upperBound + 1)
            for (index, slot) in slots.enumerated() where index == count - 1 || slots[index + 1].center.x - slot.center.x > 6 {
                let x = index == count - 1 ? slot.center.x : slot.center.x - slot.width / 2 + 4
                #expect(HandLayout.index(atX: x, count: count, metrics: metrics) == index)
            }
        }
    }

    @Test func attackersLeanTowardTheDefenderAndBlockersMeetThem() {
        let mine = Fixtures.card("a", ["Creature"])
        let theirs = Fixtures.card("b", ["Creature"])
        let players = [Fixtures.player("me", you: true, battlefield: [mine]), Fixtures.player("o", battlefield: [theirs])]
        let calm = TableLayout.make(LayoutInput(state: Fixtures.state(players), viewport: Fixtures.cover))
        let combat = [CombatGroup(attackerIds: ["a"], blockerIds: ["b"], defenderId: "o", defenderName: "o", blocked: true)]
        let fight = TableLayout.make(LayoutInput(state: Fixtures.state(players, combat: combat), viewport: Fixtures.cover))
        #expect(fight.pieces[.card("a")]!.position.z < calm.pieces[.card("a")]!.position.z)
        #expect(abs(fight.pieces[.card("b")]!.position.x - fight.pieces[.card("a")]!.position.x) < 0.01)
        #expect(fight.pieces[.card("b")]!.position.z < fight.pieces[.card("a")]!.position.z)
    }

    @Test func attachmentsTuckBehindTheirHost() {
        let host = Fixtures.card("host", ["Creature"])
        var aura = Fixtures.card("aura", ["Enchantment"])
        aura.attachedTo = "host"
        let layout = TableLayout.make(LayoutInput(state: Fixtures.state([Fixtures.player("me", you: true, battlefield: [host, aura])]), viewport: Fixtures.cover))
        #expect(layout.pieces[.card("aura")]!.position.y < layout.pieces[.card("host")]!.position.y)
        #expect(layout.pieces[.card("aura")]!.position.z < layout.pieces[.card("host")]!.position.z)
    }
}

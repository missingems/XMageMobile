import CoreGraphics
import simd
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
            #expect(near.y <= viewport.height - ScreenMetrics(viewport: viewport).tableBottom + 2)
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

    @Test func landsStackByNameAndSpreadWhenOpened() {
        let lands = [("a", "Swamp"), ("b", "Island"), ("c", "Swamp"), ("d", "Swamp"), ("e", "Swamp")].map {
            Fixtures.card($0.0, ["Land"], tapped: $0.0 == "e", name: $0.1)
        }
        var input = LayoutInput(state: Fixtures.state([Fixtures.player("me", you: true, battlefield: lands)]), viewport: Fixtures.cover)
        let closed = TableLayout.make(input)
        #expect(closed.pieces[.card("d")]!.stackCount == 3)
        #expect(closed.pieces[.card("a")]!.stackCount == nil && closed.pieces[.card("e")]!.stackCount == nil)
        #expect(closed.pieces[.card("d")]!.position.x - closed.pieces[.card("a")]!.position.x < LandTile.width / 2)
        input.openLands = LandTile.key(lands[0], ownerId: "me")
        let open = TableLayout.make(input)
        #expect(lands.allSatisfy { open.pieces[.card($0.id)]!.stackCount == nil })
        #expect(open.pieces[.card("c")]!.position.x - open.pieces[.card("a")]!.position.x >= LandTile.width * 0.9)
    }

    @Test func payingSpreadsLandsThatCanPay() {
        var lands = (0..<4).map { Fixtures.card("l\($0)", ["Land"], name: "Swamp") }
        for index in lands.indices { lands[index].playable = true }
        var input = LayoutInput(state: Fixtures.state([Fixtures.player("me", you: true, battlefield: lands)]), viewport: Fixtures.cover)
        input.isPaying = true
        let layout = TableLayout.make(input)
        #expect(lands.allSatisfy { layout.pieces[.card($0.id)]!.stackCount == nil && !layout.pieces[.card($0.id)]!.hidden })
    }

    @Test(arguments: [1, 2, 3])
    func battlefieldsNeverOverlap(opponents: Int) {
        let players = (0...opponents).map { Fixtures.player("p\($0)", you: $0 == 0) }
        let seats = Array(TableLayout.make(LayoutInput(state: Fixtures.state(players), viewport: Fixtures.cover)).seats.values)
        for (index, seat) in seats.enumerated() {
            let half = seat.rowWidth / 2 + 0.15
            for across in 0...30 {
                for along in 0...30 {
                    let x = -half + 2 * half * Float(across) / 30
                    let point = seat.point(x, seat.back + (seat.front - seat.back) * Float(along) / 30)
                    #expect(!seats.enumerated().contains { $0.offset != index && $0.element.contains(point, margin: 0) })
                }
            }
        }
    }

    @Test func handShrinksWhenLowered() {
        let open = ScreenMetrics(viewport: Fixtures.cover)
        let tucked = ScreenMetrics(viewport: Fixtures.cover, isHandTucked: true)
        #expect(tucked.handPeek < open.handPeek / 2)
        #expect(HandLayout.slots(count: 7, metrics: tucked)[3].width < HandLayout.slots(count: 7, metrics: open)[3].width)
    }

    @Test(arguments: [2, 3], [3, 10, 24])
    func everyPlayerKeepsToTheirOwnSide(opponents: Int, count: Int) {
        let players = (0...opponents).map { Fixtures.player("p\($0)", you: $0 == 0, battlefield: Fixtures.crowd("p\($0)-", count)) }
        let layout = TableLayout.make(LayoutInput(state: Fixtures.state(players), viewport: Fixtures.cover))
        for player in players {
            for card in player.battlefield {
                let position = layout.pieces[.card(card.id)]!.position
                let owners = players.filter { layout.seats[$0.id]!.contains(position, margin: 0) }.map(\.id)
                #expect(owners == [player.id])
            }
        }
        let piles = players.flatMap { player in [PieceID.library(player.id), .graveyard(player.id), .exile(player.id)].map { layout.pieces[$0]! } }
        for (index, pile) in piles.enumerated() {
            #expect(!layout.seats.values.contains { $0.contains(pile.position, margin: 0) })
            for other in piles.dropFirst(index + 1) {
                #expect(simd_distance(pile.position, other.position) > 0.35)
            }
        }
    }

    @Test func playIsPassedAroundTheTableToTheLeft() {
        let players = [Fixtures.player("x"), Fixtures.player("me", you: true), Fixtures.player("next"), Fixtures.player("third")]
        let layout = TableLayout.make(LayoutInput(state: Fixtures.state(players), viewport: Fixtures.cover))
        #expect(layout.seats["next"]!.origin.x < -1)
        #expect(layout.seats["third"]!.origin.z < -1.5)
        #expect(layout.seats["x"]!.origin.x > 1)
    }

    @Test func lookingAtAPlayerSeatsThemAcross() {
        let players = ["me", "a", "b", "c"].map { Fixtures.player($0, you: $0 == "me", battlefield: [Fixtures.card("\($0)-1", ["Creature"])]) }
        var input = LayoutInput(state: Fixtures.state(players), viewport: Fixtures.cover)
        input.focusedPlayerId = "a"
        let layout = TableLayout.make(input)
        #expect(layout.seats["a"] == .duelTheirs)
        #expect(layout.pieces[.card("a-1")]!.hidden == false && layout.pieces[.card("me-1")]!.hidden == false)
        #expect(layout.pieces[.card("b-1")]!.hidden && layout.pieces[.card("c-1")]!.hidden)
    }

    @Test func attachmentsHideWithTheirHost() {
        func attached(_ id: String, to host: String) -> Card {
            var card = Fixtures.card(id, ["Artifact"])
            card.attachedTo = host
            return card
        }
        let players = ["me", "a", "b"].map { id in
            Fixtures.player(id, you: id == "me", battlefield: [Fixtures.card("\(id)-1", ["Creature"]), attached("\(id)-gear", to: "\(id)-1")]
                + (id == "b" ? [attached("aura", to: "a-1"), attached("curse", to: "me")] : []))
        }
        var input = LayoutInput(state: Fixtures.state(players), viewport: Fixtures.cover)
        input.focusedPlayerId = "a"
        let layout = TableLayout.make(input)
        #expect(!layout.pieces[.card("a-gear")]!.hidden && !layout.pieces[.card("me-gear")]!.hidden && !layout.pieces[.card("aura")]!.hidden)
        #expect(layout.pieces[.card("b-gear")]!.hidden && layout.pieces[.card("curse")]!.hidden)
    }

    @Test func blockersStandInFrontOfAnAttackerFromTheSide() {
        let players = ["me", "left", "across", "right"].map { Fixtures.player($0, you: $0 == "me", battlefield: [Fixtures.card("\($0)-1", ["Creature"])]) }
        let combat = [CombatGroup(attackerIds: ["left-1"], blockerIds: ["me-1"], defenderId: "me", defenderName: "me", blocked: true)]
        let layout = TableLayout.make(LayoutInput(state: Fixtures.state(players, combat: combat), viewport: Fixtures.cover))
        let attacker = layout.pieces[.card("left-1")]!.position
        let blocker = layout.pieces[.card("me-1")]!.position
        #expect(blocker.x > attacker.x + 0.5 && abs(blocker.z - attacker.z) < 0.01)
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

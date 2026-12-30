import Testing
@testable import XMage

struct PortalTokenTests {
    private func creature(_ rules: [String], _ counters: [Counter] = []) -> Card {
        var card = Fixtures.card("c", ["Creature"])
        card.power = "2"
        card.toughness = "2"
        card.rules = rules
        card.counters = counters
        return card
    }

    @Test func countersComeAfterKeywords() {
        let tokens = PortalToken.tokens(for: creature(["Flying", "First strike, lifelink"], [Counter(name: "+1/+1", count: 2)]))
        #expect(tokens.map(\.id) == ["flying", "firstStrike", "lifelink", "+1/+1"])
        #expect(tokens.last?.text == "+2")
    }

    @Test func tooManyTokensKeepTheCounters() {
        let tokens = PortalToken.tokens(for: creature(["Flying", "Haste", "Trample", "Vigilance"], [Counter(name: "stun", count: 1)]))
        #expect(tokens.map(\.id) == ["more", "flying", "haste", "stun"])
    }

    @Test func countersAndDamageColourTheNumbers() {
        let grown = PortalStat.of(creature([], [Counter(name: "+1/+1", count: 1)]))
        #expect(grown == PortalStat(text: "2/2", power: .grown, toughness: .grown))
        var hurt = creature([], [Counter(name: "+1/+1", count: 1)])
        hurt.damage = 1
        #expect(PortalStat.of(hurt) == PortalStat(text: "2/1", power: .grown, toughness: .hurt))
        #expect(PortalStat.of(creature([], [Counter(name: "-1/-1", count: 1)]))?.power == .hurt)
        #expect(PortalStat.of(creature([])) == PortalStat(text: "2/2"))
    }

    @Test func loyaltyIsNotShownTwice() {
        var walker = Fixtures.card("w", ["Planeswalker"])
        walker.loyalty = "4"
        walker.counters = [Counter(name: "loyalty", count: 4)]
        #expect(PortalToken.tokens(for: walker).isEmpty)
    }

    @Test func flyingComesFromRulesOrACounter() {
        #expect(PortalToken.isFlying(creature(["Flying (It can only be blocked by flyers.)"])))
        #expect(PortalToken.isFlying(creature([], [Counter(name: "flying", count: 1)])))
        #expect(!PortalToken.isFlying(creature(["Can block creatures with flying"])))
    }
}

import Foundation
import Testing
@testable import XMage

struct FormatRulesTests {
    private func fact(_ name: String, type: String = "Instant", colors: [String] = [], _ legal: [String: String] = [:]) -> CardFacts {
        CardFacts(name: name, typeLine: type, manaValue: 1, manaCost: "", colors: colors, colorIdentity: colors, set: "", number: "",
                  rarity: "", legalities: legal, checked: .now)
    }

    private func deck(_ lines: [DeckLine]) -> DeckList { DeckList(name: "Test", lines: lines) }

    @Test func countsCardsBeforeAskingForFacts() {
        let rules = FormatRules.rules(for: "Constructed - Modern")
        #expect(rules.check(deck([DeckLine(count: 40, name: "Island")]), facts: [:]) == .illegal("40 of 60 cards"))
        #expect(rules.check(deck([DeckLine(count: 60, name: "Island")]), facts: [:]) == .unknown)
    }

    @Test func constructedLimitsCopiesAndBans() {
        let rules = FormatRules.rules(for: "Constructed - Modern")
        let island = fact("Island", type: "Basic Land — Island", ["modern": "legal"])
        let shock = fact("Shock", ["modern": "legal"])
        let flash = fact("Flash", ["modern": "banned"])
        let facts = ["Island": island, "Shock": shock, "Flash": flash]
        #expect(rules.check(deck([DeckLine(count: 56, name: "Island"), DeckLine(count: 4, name: "Shock")]), facts: facts) == .legal)
        #expect(rules.check(deck([DeckLine(count: 55, name: "Island"), DeckLine(count: 5, name: "Shock")]), facts: facts) == .illegal("5 copies of Shock"))
        #expect(rules.check(deck([DeckLine(count: 59, name: "Island"), DeckLine(count: 1, name: "Flash")]), facts: facts) == .illegal("Flash is banned"))
        #expect(rules.check(deck([DeckLine(count: 60, name: "Island"), DeckLine(count: 16, name: "Shock", section: .side)]), facts: facts)
                == .illegal("16 of 15 sideboard cards"))
    }

    @Test func commanderNeedsLeaderAndColors() {
        let rules = FormatRules.rules(for: "Variant Magic - Commander")
        let facts = ["Boss": fact("Boss", type: "Legendary Creature", colors: ["U"], ["commander": "legal"]),
                     "Island": fact("Island", type: "Basic Land — Island", colors: ["U"], ["commander": "legal"]),
                     "Mountain": fact("Mountain", type: "Basic Land — Mountain", colors: ["R"], ["commander": "legal"])]
        let boss = DeckLine(count: 1, name: "Boss", section: .commander)
        #expect(rules.check(deck([DeckLine(count: 100, name: "Island")]), facts: facts) == .illegal("No commander"))
        #expect(rules.check(deck([boss, DeckLine(count: 99, name: "Island")]), facts: facts) == .legal)
        #expect(rules.check(deck([boss, DeckLine(count: 98, name: "Island"), DeckLine(count: 1, name: "Mountain")]), facts: facts)
                == .illegal("Mountain is off-colour"))
    }

    @Test func cardsWithoutLegalityDataStayUnknown() {
        let rules = FormatRules.rules(for: "Constructed - Modern")
        #expect(rules.check(deck([DeckLine(count: 60, name: "Island")]), facts: ["Island": fact("Island", type: "Basic Land — Island")]) == .unknown)
    }

    @Test func unknownFormatsAreNeverCalledLegal() {
        #expect(FormatRules.rules(for: "Block Constructed - Theros").check(deck([DeckLine(count: 60, name: "Island")]), facts: [:]) == .unknown)
        #expect(FormatRules.rules(for: "Constructed - Freeform Unlimited").check(deck([DeckLine(count: 1, name: "Island")]), facts: [:]) == .legal)
    }

    @Test func readsDecksWithWindowsLineEndings() {
        let list = DeckParser.parse("NAME:Burn\r\n4 [M21:1] Shock\r\n56 Mountain\r\n", name: "")
        #expect(list.name == "Burn")
        #expect(list.count == 60)
    }

    @Test func partnersSurviveSavingAndLoading() {
        let text = "Commander\n1 Boss\n1 Partner\n\nDeck\n98 Island\n"
        let saved = DeckParser.parse(DeckParser.parse(text, name: "").dck, name: "")
        #expect(saved.commanders.map(\.name) == ["Boss", "Partner"])
        #expect(saved.count == 100)
    }

    @Test func companionsAreLeftToTheServer() {
        let rules = FormatRules.rules(for: "Variant Magic - Commander")
        let saved = DeckParser.parse("99 Island\nSB: 1 Boss\nSB: 1 Helper", name: "")
        let facts = Dictionary(uniqueKeysWithValues: ["Boss", "Helper", "Island"].map {
            ($0, fact($0, type: $0 == "Island" ? "Basic Land — Island" : "Creature", ["commander": "legal"]))
        })
        #expect(rules.check(saved, facts: facts) == .unknown)
    }

    @Test func constructedSideboardsStaySideboards() {
        #expect(DeckParser.parse("60 Island\nSB: 1 Shock", name: "").commanders.isEmpty)
    }

    @Test func rulebreakersAreLeftToTheServer() {
        let rules = FormatRules.rules(for: "Variant Magic - Commander")
        for (leader, size) in [("Seluma, Light of Aysen", 99), ("Whtz, the Bibliophile", 199)] {
            let saved = DeckParser.parse("\(size) Swamp\nSB: 1 \(leader)", name: "")
            let facts = ["Swamp": fact("Swamp", type: "Basic Land — Swamp", colors: ["B"], ["commander": "legal"]),
                         leader: fact(leader, type: "Legendary Creature", colors: ["W"], ["commander": "legal"])]
            #expect(rules.check(saved, facts: facts) == .unknown)
        }
    }
}

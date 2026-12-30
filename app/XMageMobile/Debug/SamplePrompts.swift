#if DEBUG
import Foundation

enum SamplePrompts {
    static var choice: Prompt {
        var prompt = Prompt(kind: .choice, message: "Choose a creature type")
        prompt.choices = ["Angel", "Assassin", "Beast", "Cleric", "Demon", "Dragon", "Elemental", "Elf", "Goblin", "Human", "Spirit", "Zombie"]
            .map { PromptChoice(id: $0, label: $0) }
        prompt.required = true
        return prompt
    }

    static var ability: Prompt {
        var prompt = Prompt(kind: .ability, message: "Choose spell or ability to play\nLiliana of the Veil")
        prompt.choices = [
            PromptChoice(id: "1", label: "+1: Each player discards a card."),
            PromptChoice(id: "2", label: "−2: Target player sacrifices a creature of their choice."),
            PromptChoice(id: "3", label: "{1}{B}{B}, {T}: Draw a card, then you lose 1 life. Activate only as a sorcery.")
        ]
        return prompt
    }

    static var amount: Prompt {
        var prompt = Prompt(kind: .amount, message: "Announce the value for {X} — Walking Ballista")
        prompt.min = 0
        prompt.max = 7
        return prompt
    }

    static var multiAmount: Prompt {
        var prompt = Prompt(kind: .multiAmount, message: "Assign 5 damage")
        prompt.rows = [AmountRow(label: "Ragavan, Nimble Pilferer", min: 0, max: 5, value: 3),
                       AmountRow(label: "Resplendent Angel", min: 0, max: 5, value: 2)]
        prompt.min = 5
        prompt.max = 5
        prompt.required = true
        return prompt
    }

    static var pile: Prompt {
        var prompt = Prompt(kind: .pile, message: "Fact or Fiction: choose a pile to put into your hand")
        let hand = SampleStates.duel.hand
        prompt.pile1 = Array(hand.prefix(2))
        prompt.pile2 = Array(hand.suffix(3))
        prompt.required = true
        return prompt
    }

    static var target: Prompt {
        var prompt = Prompt(kind: .target, message: "Select a creature card from your graveyard")
        prompt.cards = ["Grief", "Orcish Bowmasters", "Sheoldred, the Apocalypse", "Dauthi Voidwalker", "Fatal Push"].enumerated().map { index, name in
            var card = Card(id: "t\(index)", name: name)
            card.choosable = name != "Fatal Push"
            card.types = name == "Fatal Push" ? ["Instant"] : ["Creature"]
            return card
        }
        prompt.required = false
        return prompt
    }

    static var mulligan: Prompt {
        var prompt = Prompt(kind: .ask, message: "Mulligan down to 6 cards?")
        prompt.yesLabel = "Mulligan"
        prompt.noLabel = "Keep"
        return prompt
    }

    static var ask: Prompt {
        var prompt = Prompt(kind: .ask, message: "You still have mana in your mana pool and it will be lost. Pass anyway?")
        prompt.yesLabel = "Yes"
        prompt.noLabel = "No"
        return prompt
    }
}
#endif

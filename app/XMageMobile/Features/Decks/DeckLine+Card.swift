extension DeckLine {
    var deckCard: DeckCard {
        DeckCard(name: name, set: set ?? "", number: number ?? "", count: count)
    }
}

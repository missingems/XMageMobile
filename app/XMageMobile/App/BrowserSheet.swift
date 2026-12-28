nonisolated enum BrowserSheet: String, Identifiable, Sendable {
    case welcome
    case newTable
    case importDeck

    var id: Self { self }
}

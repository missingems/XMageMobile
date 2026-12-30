nonisolated enum DeckVerdict: Hashable, Sendable {
    case legal
    case illegal(String)
    case unknown

    var problem: String? {
        if case let .illegal(reason) = self { reason } else { nil }
    }
}

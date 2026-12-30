import Foundation

nonisolated struct PortalAbility: Equatable, Sendable {
    var name: String
    var rule: String

    static func of(_ card: Card, in state: GameState) -> PortalAbility? {
        guard card.isAbility || (card.sourceId ?? card.id) != card.id else { return nil }
        let name = card.sourceName ?? card.sourceId.flatMap { state.card(withId: $0) }?.name ?? card.name
        return PortalAbility(name: name, rule: card.rules.joined(separator: "\n"))
    }
}

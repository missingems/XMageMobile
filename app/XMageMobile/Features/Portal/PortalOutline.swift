import SwiftUI

nonisolated enum PortalOutline: Equatable, Sendable {
    case playable, target, attack

    var color: Color {
        switch self {
        case .playable: .white
        case .target: PortalStyle.accent
        case .attack: PortalStyle.danger
        }
    }

    static func of(_ card: Card, mode: Prompt.Mode?, targets: Set<String>, attacking: Bool, hasPrompt: Bool) -> PortalOutline? {
        if targets.contains(card.id) { return .target }
        if attacking { return .attack }
        if card.selected { return .target }
        if card.choosable { return mode == .attack || mode == .block ? .playable : .target }
        return hasPrompt && card.playable ? .playable : nil
    }
}

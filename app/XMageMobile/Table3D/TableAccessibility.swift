import SwiftUI

struct TableAccessibility: View {
    let model: TableModel
    let input: TableInput

    @Environment(GameStore.self) private var store

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            if let layout = model.layout, let state = store.game {
                ForEach(items(layout, state), id: \.id) { item in
                    Color.clear
                        .frame(width: max(20, item.rect.width), height: max(20, item.rect.height))
                        .accessibilityElement()
                        .accessibilityLabel(item.label)
                        .accessibilityAddTraits(item.actionable ? .isButton : .isImage)
                        .accessibilityAction { input.tap(item.id, state: state) }
                        .accessibilityAction(named: "Show card") {
                            if let card = item.card { input.inspect(card) }
                        }
                        .position(x: item.rect.midX, y: item.rect.midY)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private struct Item {
        let id: PieceID
        let rect: CGRect
        let label: String
        let actionable: Bool
        let card: Card?
    }

    private func items(_ layout: TableLayout, _ state: GameState) -> [Item] {
        layout.pieces.compactMap { id, placement -> Item? in
            guard !placement.hidden, let label = label(id, placement, state) else { return nil }
            let actionable = placement.glow == .playable || placement.glow == .target || placement.glow == .selected || placement.kind == .rift || placement.zone == .graveyard || placement.zone == .command
            return Item(id: id, rect: TableHitTest.rect(of: placement, camera: layout.camera), label: label, actionable: actionable, card: placement.card)
        }
        .sorted { ($0.rect.minY, $0.rect.minX) < ($1.rect.minY, $1.rect.minX) }
    }

    private func label(_ id: PieceID, _ placement: Placement, _ state: GameState) -> String? {
        let owner = state.player(withId: placement.ownerId)
        let whose = owner?.isYou == true ? "Your" : "\(owner?.name ?? "Opponent")’s"
        switch id {
        case .library: return "\(whose) library, \(placement.pileCount ?? 0) cards"
        case .graveyard: return "\(whose) graveyard, \(placement.pileCount ?? 0) cards"
        case .exile: return "\(whose) exile, \(placement.pileCount ?? 0) cards"
        case .command: return "\(whose) command zone \(placement.card?.name ?? "")"
        case .card:
            guard let card = placement.card else { return nil }
            var parts = [placement.zone == .hand ? "In hand" : placement.zone == .stack ? "On the stack" : whose, card.name]
            if card.showsPowerToughness, let power = card.power, let toughness = card.toughness { parts.append("\(power) \(toughness)") }
            if card.isTapped { parts.append("tapped") }
            if state.attackerIds.contains(card.id) { parts.append("attacking") }
            if state.blockerIds.contains(card.id) { parts.append("blocking") }
            if let count = placement.stackCount { parts.append("stack of \(count)") }
            if card.playable { parts.append("playable") }
            if card.choosable { parts.append("can be chosen") }
            return parts.joined(separator: ", ")
        }
    }
}

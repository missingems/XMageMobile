import SwiftUI

enum TableArrows {
    static func make(model: TableModel, state: GameState) -> [TableArrow] {
        var arrows: [TableArrow] = []
        for group in state.combat {
            guard let defender = group.defenderId, group.blockerIds.isEmpty, let end = model.screenPoint(of: defender) else { continue }
            for id in group.attackerIds {
                guard let start = model.screenPoint(of: id) else { continue }
                arrows.append(TableArrow(from: start, to: end, color: Theme.rose, width: 7))
            }
        }
        for (index, spell) in state.stack.prefix(2).enumerated() {
            guard let start = model.screenPoint(of: spell.id) else { continue }
            for target in spell.targetIds ?? [] {
                guard let end = model.screenPoint(of: target) else { continue }
                arrows.append(TableArrow(from: start, to: end, color: index == 0 ? Theme.azure : Theme.azure.opacity(0.55), width: index == 0 ? 7 : 5))
            }
        }
        if let drag = model.dragArrow {
            arrows.append(TableArrow(from: drag.from, to: drag.to, color: drag.valid ? Theme.ember : Theme.parchment, width: 10))
        }
        return arrows
    }
}

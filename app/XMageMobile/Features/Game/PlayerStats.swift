import SwiftUI

enum PlayerStats {
    static func stats(for player: Player, in state: GameState, showsHand: Bool) -> [PlayerStat] {
        var stats: [PlayerStat] = []
        if showsHand {
            stats.append(PlayerStat(id: "hand", symbol: "rectangle.portrait.on.rectangle.portrait.fill", text: "\(player.handCount)", fill: Theme.ink, label: "\(player.handCount) cards in hand"))
        }
        for counter in player.counters where counter.count > 0 {
            let symbol = counter.name.lowercased() == "poison" ? "drop.triangle.fill" : counter.name.lowercased() == "energy" ? "bolt.fill" : counter.name.lowercased() == "experience" ? "star.fill" : "circle.fill"
            let fill = counter.name.lowercased() == "poison" ? Color(red: 0.2, green: 0.4, blue: 0.18) : Theme.ink
            stats.append(PlayerStat(id: counter.name, symbol: symbol, text: "\(counter.count)", fill: fill, label: "\(counter.count) \(counter.name)"))
        }
        if player.isMonarch {
            stats.append(PlayerStat(id: "monarch", symbol: "crown.fill", text: "", fill: Theme.brassDark, label: "Monarch"))
        }
        if player.hasInitiative == true {
            stats.append(PlayerStat(id: "initiative", symbol: "flame.fill", text: "", fill: Theme.brassDark, label: "Has the initiative"))
        }
        if state.isCommander {
            if let tax = player.commanders?.map(\.tax).max(), tax > 0 {
                stats.append(PlayerStat(id: "tax", symbol: "arrow.up.circle.fill", text: "+\(tax)", fill: Theme.ink, label: "Commander tax \(tax)"))
            }
            for source in state.players where source.id != player.id {
                for commander in source.commanders ?? [] {
                    let amount = source.commanderDamage(from: commander.id, to: player.id)
                    guard amount > 0 else { continue }
                    let fill = amount >= 15 ? Theme.rose : Color(red: 0.36, green: 0.16, blue: 0.2)
                    stats.append(PlayerStat(id: "cmd-\(commander.id)", symbol: "shield.fill", text: "\(amount)/21", fill: fill,
                                            label: "\(amount) of 21 commander damage from \(commander.name)"))
                }
            }
        }
        return stats
    }
}

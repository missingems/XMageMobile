import SwiftUI

struct TurnRibbon: View {
    let call: TurnCall
    let unit: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            Text(call.mine ? "Your Turn" : "\(call.name)’s Turn")
                .font(.display(34 * unit))
            Text("Turn \(call.number)")
                .font(.display(14 * unit))
                .opacity(0.8)
        }
        .foregroundStyle(call.mine ? Theme.gold : Theme.paper)
        .padding(.horizontal, 44 * unit)
        .padding(.vertical, 10 * unit)
        .background {
            HUDPlate(fill: Theme.panelDark, radius: 24 * unit, edge: call.mine ? Theme.accent : Theme.rose)
        }
        .accessibilityElement(children: .combine)
    }
}

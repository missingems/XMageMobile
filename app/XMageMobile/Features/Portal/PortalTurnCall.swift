import SwiftUI

struct PortalTurnCall: View {
    let call: TurnCall
    let unit: CGFloat

    var body: some View {
        Text(call.mine ? "Your Turn" : "Their Turn")
            .font(PortalStyle.font(46 * unit))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.7), radius: 2, y: 2)
            .shadow(color: call.mine ? PortalStyle.accent : PortalStyle.danger, radius: 18)
            .fixedSize()
    }
}

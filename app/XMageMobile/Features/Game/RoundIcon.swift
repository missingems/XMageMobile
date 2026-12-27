import SwiftUI

struct RoundIcon: View {
    let symbol: String
    let unit: CGFloat

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14 * unit, weight: .heavy))
            .foregroundStyle(Theme.parchment)
            .frame(width: 36 * unit, height: 36 * unit)
            .background {
                Circle()
                    .fill(Theme.walnut.gradient)
                    .strokeBorder(Theme.brass.gradient, lineWidth: 2.5)
                    .shadow(color: .black.opacity(0.45), radius: 3, y: 2)
            }
            .contentShape(.circle)
    }
}

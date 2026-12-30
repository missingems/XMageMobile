import SwiftUI

struct PortalTokenView: View {
    let token: PortalToken
    let size: CGFloat

    var body: some View {
        HStack(spacing: size * 0.08) {
            if let symbol = token.symbol {
                Image(systemName: symbol).font(.system(size: size * 0.48, weight: .bold))
            }
            if let text = token.text {
                Text(text).font(PortalStyle.font(size * 0.62)).contentTransition(.numericText())
            }
        }
        .lineLimit(1)
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.6), radius: 0.5, y: 0.5)
        .fixedSize()
        .padding(.horizontal, size * 0.18)
        .frame(minWidth: size, minHeight: size, maxHeight: size)
        .background {
            Capsule()
                .fill(LinearGradient(colors: enamel, startPoint: .top, endPoint: .bottom))
                .strokeBorder(LinearGradient(colors: [Color(white: 0.96), Color(white: 0.42), Color(white: 0.75)], startPoint: .top, endPoint: .bottom),
                              lineWidth: max(size * 0.08, 1))
                .shadow(color: .black.opacity(0.55), radius: size * 0.08, y: size * 0.05)
        }
    }

    private var enamel: [Color] {
        switch token.tone {
        case .ability: [Color(red: 0.20, green: 0.24, blue: 0.32), Color(red: 0.07, green: 0.09, blue: 0.13)]
        case .growth: [Color(red: 0.20, green: 0.66, blue: 0.36), Color(red: 0.04, green: 0.34, blue: 0.17)]
        case .harm: [Color(red: 0.85, green: 0.25, blue: 0.22), Color(red: 0.45, green: 0.05, blue: 0.06)]
        case .other: [Color(red: 0.88, green: 0.60, blue: 0.18), Color(red: 0.50, green: 0.27, blue: 0.03)]
        }
    }
}

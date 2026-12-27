import SwiftUI

struct ManaGem: View {
    let token: String
    var size: CGFloat = 20

    var body: some View {
        let colors = token.uppercased().split(separator: "/").compactMap { ManaColor(rawValue: String($0)) }
        ZStack {
            Circle().fill(fill(colors))
            Circle()
                .fill(LinearGradient(colors: [.white.opacity(0.55), .clear], startPoint: .top, endPoint: .center))
                .padding(size * 0.1)
            Circle().strokeBorder(Theme.brassRim, lineWidth: max(1, size * 0.08))
            face(colors)
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel(colors.isEmpty ? token : colors.map(\.title).joined(separator: " or "))
    }

    @ViewBuilder
    private func face(_ colors: [ManaColor]) -> some View {
        switch token.uppercased() {
        case "T", "Q":
            Image(systemName: token.uppercased() == "T" ? "arrow.turn.down.right" : "arrow.turn.up.left")
                .font(.system(size: size * 0.52, weight: .black))
                .foregroundStyle(Theme.ink)
        case "C":
            Image(systemName: "diamond.fill")
                .font(.system(size: size * 0.48, weight: .black))
                .foregroundStyle(Theme.ink.opacity(0.75))
        default:
            if let first = colors.first, !token.contains("P"), colors.count == 1, Int(token.prefix(1)) == nil {
                Image(systemName: first.symbol)
                    .font(.system(size: size * 0.5, weight: .black))
                    .foregroundStyle(first == .white ? Theme.walnutDark : .white)
            } else {
                Text(label(colors))
                    .font(.system(size: size * 0.6, weight: .heavy, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(colors.isEmpty ? Theme.ink : .white)
                    .shadow(color: .black.opacity(colors.isEmpty ? 0 : 0.6), radius: 1)
            }
        }
    }

    private func label(_ colors: [ManaColor]) -> String {
        if token.uppercased().hasSuffix("/P") { return "♥" }
        if colors.count > 1 { return "" }
        return String(token.split(separator: "/").first ?? "")
    }

    private func fill(_ colors: [ManaColor]) -> AnyShapeStyle {
        if colors.count > 1 {
            return AnyShapeStyle(LinearGradient(stops: [
                .init(color: colors[0].light, location: 0), .init(color: colors[0].dark, location: 0.48),
                .init(color: colors[1].dark, location: 0.52), .init(color: colors[1].light, location: 1)
            ], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        let light = colors.first?.light ?? Color(red: 0.90, green: 0.88, blue: 0.84)
        let dark = colors.first?.dark ?? Color(red: 0.55, green: 0.53, blue: 0.50)
        return AnyShapeStyle(RadialGradient(colors: [light, dark], center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.8))
    }
}

import SwiftUI

struct ColorBreakdown: View {
    let pips: [String: Int]

    var body: some View {
        let total = max(1, pips.values.reduce(0, +))
        VStack(spacing: 5) {
            ForEach(ManaColor.allCases.filter { pips[$0.rawValue] != nil }, id: \.self) { color in
                HStack(spacing: 7) {
                    ManaGem(token: color.rawValue, size: 20)
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.ink.opacity(0.7))
                            Capsule()
                                .fill(LinearGradient(colors: [color.light, color.dark], startPoint: .top, endPoint: .bottom))
                                .frame(width: max(8, proxy.size.width * CGFloat(pips[color.rawValue] ?? 0) / CGFloat(total)))
                        }
                    }
                    .frame(height: 10)
                    Text("\((pips[color.rawValue] ?? 0) * 100 / total)%")
                        .font(.body(13, weight: .bold))
                        .frame(width: 38, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

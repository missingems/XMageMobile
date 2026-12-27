import SwiftUI

struct ManaCurveView: View {
    let curve: [Int]

    var body: some View {
        let peak = max(1, curve.max() ?? 1)
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(Array(curve.enumerated()), id: \.offset) { cost, count in
                VStack(spacing: 3) {
                    Text(count, format: .number)
                        .font(.body(13, weight: .heavy))
                        .opacity(count == 0 ? 0.35 : 1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                    UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6)
                        .fill(LinearGradient(colors: [Theme.brassLight, Theme.brass, Theme.brassDark], startPoint: .top, endPoint: .bottom))
                        .frame(height: max(3, 62 * CGFloat(count) / CGFloat(peak)))
                    Text(cost == 7 ? "7+" : "\(cost)")
                        .font(.display(13))
                        .foregroundStyle(Theme.brassLight)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel("\(count) cards costing \(cost == 7 ? "7 or more" : "\(cost)")")
            }
        }
        .frame(height: 100, alignment: .bottom)
    }
}

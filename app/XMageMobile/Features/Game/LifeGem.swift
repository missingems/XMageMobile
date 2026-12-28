import SwiftUI

struct LifeGem: View {
    let life: Int
    let size: CGFloat

    var body: some View {
        Text(life, format: .number)
            .font(.display(size))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(life <= 5 ? .white : Theme.gold)
            .contentTransition(.numericText(value: Double(life)))
            .animation(.snappy, value: life)
            .padding(.horizontal, size * 0.3)
            .frame(minWidth: size * 1.5, minHeight: size * 1.25)
            .background {
                CutCorner(size: size * 0.35)
                    .fill(life <= 5 ? Theme.rose : Theme.ink)
                    .strokeBorder(Theme.lineDark, lineWidth: 1.5)
            }
    }
}

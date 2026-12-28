import SwiftUI

struct RoundStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    var size: CGFloat = 34
    var label = "Amount"

    var body: some View {
        HStack(spacing: size * 0.45) {
            Button { change(-1) } label: { Image(systemName: "minus") }
                .buttonStyle(.round(max(44, size * 1.25)))
                .disabled(value <= range.lowerBound)
                .buttonRepeatBehavior(.enabled)
                .accessibilityLabel("Less")
            Text(value, format: .number.grouping(.never))
                .font(.display(size))
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
                .frame(minWidth: size * 1.6)
                .accessibilityLabel(label)
                .accessibilityValue("\(value)")
            Button { change(1) } label: { Image(systemName: "plus") }
                .buttonStyle(.round(max(44, size * 1.25)))
                .disabled(value >= range.upperBound)
                .buttonRepeatBehavior(.enabled)
                .accessibilityLabel("More")
        }
    }

    private func change(_ step: Int) {
        Haptics.tick()
        withAnimation(.snappy(duration: 0.18)) {
            value = min(range.upperBound, max(range.lowerBound, value + step))
        }
    }
}

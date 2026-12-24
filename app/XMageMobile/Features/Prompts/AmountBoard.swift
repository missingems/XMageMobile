import SwiftUI

struct AmountBoard: View {
    let range: ClosedRange<Int>
    var onSkip: (() -> Void)?
    let onChoose: (Int) -> Void

    @State private var value: Int

    init(range: ClosedRange<Int>, onSkip: (() -> Void)? = nil, onChoose: @escaping (Int) -> Void) {
        self.range = range
        self.onSkip = onSkip
        self.onChoose = onChoose
        _value = State(initialValue: range.lowerBound)
    }

    var body: some View {
        VStack(spacing: 12) {
            BrassStepper(value: $value, range: range, size: 56)
            Text(range.upperBound >= 999 ? "\(range.lowerBound) or more" : "Between \(range.lowerBound) and \(range.upperBound)")
                .font(.body(14, weight: .bold))
                .foregroundStyle(Theme.brassLight)
            if range.upperBound - range.lowerBound > 1, range.upperBound < 999 {
                Slider(value: Binding(get: { Double(value) }, set: { value = Int($0.rounded()) }),
                       in: Double(range.lowerBound)...Double(range.upperBound), step: 1)
                    .tint(Theme.ember)
                    .accessibilityLabel("Amount")
            }
            HStack(spacing: 12) {
                if let onSkip {
                    Button("Cancel", action: onSkip)
                        .buttonStyle(.game(.secondary, size: 17))
                }
                Button("Choose \(value)") { onChoose(value) }
                    .buttonStyle(.game(.primary, size: 21))
            }
        }
    }
}

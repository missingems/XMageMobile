import SwiftUI

struct MultiAmountBoard: View {
    let rows: [AmountRow]
    let total: ClosedRange<Int>
    let onChoose: ([Int]) -> Void

    @State private var values: [Int]

    init(rows: [AmountRow], total: ClosedRange<Int>, onChoose: @escaping ([Int]) -> Void) {
        self.rows = rows
        self.total = total
        self.onChoose = onChoose
        _values = State(initialValue: rows.map(\.value))
    }

    var body: some View {
        let sum = values.reduce(0, +)
        VStack(spacing: 10) {
            FittingScroll {
                VStack(spacing: 8) {
                    ForEach(rows.indices, id: \.self) { index in
                        HStack(spacing: 10) {
                            RuleText(rows[index].label, size: 16)
                                .fontWeight(.bold)
                                .lineLimit(2)
                            Spacer(minLength: 6)
                            RoundStepper(value: $values[index], range: rows[index].min...max(rows[index].min, rows[index].max),
                                         size: 24, label: rows[index].label)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 56)
                        .background(Theme.ink.opacity(0.55), in: .rect(cornerRadius: 14))
                    }
                }
            }
            HStack(spacing: 14) {
                Text("Total \(sum)")
                    .font(.display(20))
                    .foregroundStyle(total.contains(sum) ? Theme.mint : Theme.rose)
                Button("Done") { onChoose(values) }
                    .buttonStyle(.game(.primary))
                    .disabled(!total.contains(sum))
            }
        }
    }
}

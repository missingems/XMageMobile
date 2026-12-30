import SwiftUI

struct ColumnRow<Label: View>: View {
    @ViewBuilder let label: Label

    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        if size == .regular {
            label
        } else {
            HStack {
                label
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
    }
}

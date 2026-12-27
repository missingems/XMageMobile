import SwiftUI

struct FolderTab: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.display(14))
                    .lineLimit(2)
                    .minimumScaleFactor(0.95)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 2)
                Text(count, format: .number)
                    .font(.body(13, weight: .bold))
                    .opacity(0.7)
            }
            .foregroundStyle(isSelected ? Theme.ink : Theme.parchment)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                let shape = UnevenRoundedRectangle(topLeadingRadius: 12, bottomLeadingRadius: 12, bottomTrailingRadius: 4, topTrailingRadius: 4)
                if isSelected {
                    shape.fill(Theme.parchment).strokeBorder(Theme.brass, lineWidth: 2)
                } else {
                    shape.fill(Theme.walnut.opacity(0.9)).strokeBorder(Theme.brassDark, lineWidth: 1)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

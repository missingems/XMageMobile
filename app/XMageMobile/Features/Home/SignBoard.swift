import SwiftUI

struct SignBoard: View {
    var size: CGFloat = 44

    var body: some View {
        Text("XMage")
            .font(.display(size * 1.25))
            .foregroundStyle(Theme.gold)
            .accessibilityElement()
            .accessibilityLabel("XMage")
            .accessibilityAddTraits(.isHeader)
    }
}

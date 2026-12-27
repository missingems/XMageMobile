import SwiftUI

struct ScreenHeader<Trailing: View>: View {
    let title: String
    let onBack: () -> Void
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ZStack {
            Ribbon(title: title, size: 22)
            HStack(spacing: 10) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.round(46))
                .accessibilityLabel("Back")
                Spacer(minLength: 0)
                trailing
            }
        }
        .frame(height: 52)
    }
}

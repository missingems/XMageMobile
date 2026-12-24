import SwiftUI

struct CloseButton: View {
    var symbol = "xmark"
    var label = "Close"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
        }
        .buttonStyle(.round(44))
        .accessibilityLabel(label)
    }
}

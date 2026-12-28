import SwiftUI

struct PlayerRow: View {
    let name: String
    let isReady: Bool

    var body: some View {
        LabeledContent(name) {
            Text(isReady ? "Ready" : "Not Ready").foregroundStyle(isReady ? .green : .secondary)
        }
        .frame(minHeight: 40)
    }
}

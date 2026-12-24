import SwiftUI

struct NoticePanel<Content: View>: View {
    let title: String
    let onClose: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        TableModal(onDismiss: onClose) {
            TitledPanel(title: title, onClose: onClose) {
                VStack(spacing: 14) {
                    content
                    Button("All Right", action: onClose)
                        .buttonStyle(.game(.primary))
                }
            }
            .frame(maxWidth: 480)
        }
    }
}

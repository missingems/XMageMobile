import SwiftUI

struct TableModal<Content: View>: View {
    var dimming = 0.6
    var onDismiss: (() -> Void)?
    @ViewBuilder var content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShown = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.black.opacity(isShown ? dimming : 0)
                    .ignoresSafeArea()
                    .contentShape(.rect)
                    .onTapGesture {
                        guard let onDismiss else { return }
                        SoundBox.shared.play(.panelClose)
                        onDismiss()
                    }
                    .accessibilityLabel("Close")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHidden(onDismiss == nil)
                content
                    .frame(maxHeight: proxy.size.height - 12)
                    .padding(6)
                    .offset(y: isShown || reduceMotion ? 0 : proxy.size.height * 0.7)
                    .opacity(isShown ? 1 : 0)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear {
            SoundBox.shared.play(.panelOpen)
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.4, bounce: 0.22)) { isShown = true }
        }
    }
}

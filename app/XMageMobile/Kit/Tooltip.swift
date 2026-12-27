import SwiftUI

struct Tooltip: ViewModifier {
    let text: String

    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if isShown {
                    Text(text)
                        .font(.body(13, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Theme.parchment)
                                .strokeBorder(Theme.brassDark, lineWidth: 1.5)
                                .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                        }
                        .frame(width: 220)
                        .fixedSize(horizontal: false, vertical: true)
                        .alignmentGuide(.top) { $0[.bottom] + 8 }
                        .transition(.scale(scale: 0.85, anchor: .bottom).combined(with: .opacity))
                        .zIndex(20)
                }
            }
            .onLongPressGesture(minimumDuration: 0.35) {
                Haptics.tick()
                withAnimation(.spring(duration: 0.25, bounce: 0.3)) { isShown = true }
                Task {
                    try? await Task.sleep(for: .seconds(2.5))
                    withAnimation { isShown = false }
                }
            }
            .accessibilityHint(text)
    }
}

extension View {
    func tooltip(_ text: String) -> some View {
        modifier(Tooltip(text: text))
    }
}

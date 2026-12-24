import SwiftUI

struct TalkBubble: View {
    let message: ChatMessage
    let unit: CGFloat

    var body: some View {
        Text(message.text)
            .font(.system(size: 12 * unit, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.ink)
            .lineLimit(3)
            .padding(.horizontal, 10 * unit)
            .padding(.vertical, 6 * unit)
            .frame(maxWidth: 170 * unit)
            .fixedSize()
            .background {
                RoundedRectangle(cornerRadius: 12 * unit)
                    .fill(.white)
                    .strokeBorder(Theme.brass, lineWidth: 2)
                    .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
            }
            .accessibilityLabel("\(message.user) says \(message.text)")
    }
}

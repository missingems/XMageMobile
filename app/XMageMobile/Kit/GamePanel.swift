import SwiftUI

struct GamePanel<Content: View>: View {
    enum Surface { case wood, parchment }

    var surface: Surface = .wood
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(18)
            .background {
                RoundedRectangle(cornerRadius: 22)
                    .fill((surface == .wood ? Theme.walnut : Theme.parchment).gradient)
                    .strokeBorder(Theme.brass.gradient, lineWidth: 3)
                    .shadow(color: .black.opacity(0.55), radius: 14, y: 8)
            }
            .foregroundStyle(surface == .wood ? Theme.parchment : Theme.ink)
    }
}

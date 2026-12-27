import SwiftUI

struct GamePanel<Content: View>: View {
    enum Surface { case wood, parchment }

    var surface: Surface = .wood
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(28)
            .background { PanelSurface(surface: surface == .wood ? .wood : .parchment) }
            .foregroundStyle(surface == .wood ? Theme.parchment : Theme.ink)
    }
}

import SwiftUI

struct GamePanel<Content: View>: View {
    enum Surface { case panel, paper }

    var surface: Surface = .panel
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(28)
            .background { PanelSurface(surface: surface == .panel ? .panel : .paper) }
            .foregroundStyle(surface == .panel ? Theme.paper : Theme.ink)
    }
}

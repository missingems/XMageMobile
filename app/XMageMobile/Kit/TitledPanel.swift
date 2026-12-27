import SwiftUI

struct TitledPanel<Content: View>: View {
    let title: String
    var surface: GamePanel<EmptyView>.Surface = .wood
    var onClose: (() -> Void)?
    var closeSymbol = "xmark"
    var closeLabel = "Close"
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, 32)
            .padding(.top, 44)
            .padding(.bottom, 28)
            .background { PanelSurface(surface: surface) }
            .foregroundStyle(surface == .wood ? Theme.parchment : Theme.ink)
            .overlay(alignment: .top) {
                Ribbon(title: title)
                    .padding(.horizontal, 44)
                    .offset(y: -12)
            }
            .overlay(alignment: .topTrailing) {
                if let onClose {
                    CloseButton(symbol: closeSymbol, label: closeLabel, action: onClose)
                        .offset(x: 10, y: -10)
                }
            }
            .padding(.top, 14)
            .padding(.horizontal, 12)
    }
}

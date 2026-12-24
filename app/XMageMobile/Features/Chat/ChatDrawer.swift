import SwiftUI

struct ChatDrawer: View {
    var channel: ChatChannel = .lobby

    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router

    var body: some View {
        ZStack(alignment: .trailing) {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { router.openChat(false) }
                .accessibilityLabel("Close chat")
                .accessibilityAddTraits(.isButton)
            VStack(spacing: 8) {
                HStack {
                    Ribbon(title: channel == .lobby ? "Common Room" : "Table Talk", size: 18)
                    Spacer()
                    CloseButton { router.openChat(false) }
                }
                ChatPanel(channel: channel)
            }
            .padding(12)
            .frame(width: 340)
            .background { PanelSurface(surface: .wood, seed: 31).ignoresSafeArea(.container, edges: .vertical) }
            .padding(.trailing, 4)
        }
        .onAppear { if channel == .lobby { store.watchLobbyChat(true) } }
        .onDisappear { if channel == .lobby { store.watchLobbyChat(false) } }
    }
}

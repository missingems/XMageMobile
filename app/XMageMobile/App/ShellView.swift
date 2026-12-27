import SwiftUI

struct ShellView: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Theme.ink.ignoresSafeArea()
            screen
                .id(router.screen)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 1.04)))
            if router.isChatOpen {
                ChatDrawer { router.openChat(false) }
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                    .zIndex(5)
            }
            ModalLayer()
                .zIndex(10)
            if let banner = store.banner {
                Toast(text: banner)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(20)
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.2), value: store.banner)
    }

    @ViewBuilder
    private var screen: some View {
        switch router.screen {
        case .home: HomeScreen()
        case .online: OnlineScreen()
        case .computer: ComputerScreen()
        case let .decks(role): DecksScreen(role: role)
        case let .deck(id): DeckDetailScreen(id: id)
        case let .settings(tab): SettingsScreen(tab: tab)
        }
    }
}

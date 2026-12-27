import SwiftUI

struct ModalLayer: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router

    var body: some View {
        ZStack {
            if let modal = router.modal {
                TableModal(onDismiss: dismissal(modal)) {
                    panel(modal)
                }
                .id(modal)
                .transition(.opacity)
            }
            if !store.deckProblems.isEmpty {
                NoticePanel(title: "That Deck Won’t Do", onClose: store.dismissDeckProblems) {
                    FittingScroll {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(store.deckProblems, id: \.self) { problem in
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(problem.line)
                                        .font(.body(15, weight: .heavy))
                                        .foregroundStyle(Theme.brassLight)
                                    Text(problem.reason)
                                        .font(.body(14))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            if let alert = store.lobbyAlert {
                NoticePanel(title: "A Word From the Server", onClose: { store.lobbyAlert = nil }) {
                    RuleText(alert, size: 16)
                        .multilineTextAlignment(.center)
                        .lineLimit(6)
                }
            }
        }
    }

    private func dismissal(_ modal: ShellModal) -> (() -> Void)? {
        if modal == .welcome { return nil }
        return { router.dismiss() }
    }

    @ViewBuilder
    private func panel(_ modal: ShellModal) -> some View {
        switch modal {
        case .welcome: WelcomePanel()
        case .connection: ConnectionPanel()
        case .createTable: CreateTablePanel()
        case let .password(table): PasswordPanel(table: table)
        case .importDeck: ImportPanel(sample: DebugScreens.importSample)
        case let .chooseCommander(id): CommanderPanel(id: id)
        case let .renameDeck(id): RenameDeckPanel(id: id)
        case let .deleteDeck(id): DeleteDeckPanel(id: id)
        case .notificationPrimer: PrimerPanel()
        }
    }
}

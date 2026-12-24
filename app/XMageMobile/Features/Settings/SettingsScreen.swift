import SwiftUI

struct SettingsScreen: View {
    @Environment(ShellRouter.self) private var router
    @State private var tab: SettingsTab

    init(tab: SettingsTab) {
        _tab = State(initialValue: tab)
    }

    var body: some View {
        ZStack {
            RoomBackdrop(dim: 0.3)
            VStack(spacing: 8) {
                ScreenHeader(title: "Settings", onBack: router.back) {}
                BrassSegments(options: SettingsTab.allCases, selection: $tab) { $0.rawValue }
                    .frame(maxWidth: 560)
                FittingScroll {
                    pane
                        .padding(14)
                        .frame(maxWidth: 640)
                        .background { PanelSurface(surface: .wood, seed: 19) }
                        .foregroundStyle(Theme.parchment)
                        .padding(.bottom, 8)
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    @ViewBuilder
    private var pane: some View {
        switch tab {
        case .player: PlayerPane()
        case .stops: StopsPane()
        case .sound: SoundPane()
        case .advanced: AdvancedPane()
        case .about: AboutPane()
        }
    }
}

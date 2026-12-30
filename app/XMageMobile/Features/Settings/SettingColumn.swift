import SwiftUI

struct SettingColumn: View {
    let tab: SettingsTab

    var body: some View {
        List {
            switch tab {
            case .player: PlayerSettings()
            case .stops: StopsSettings()
            case .sound: SoundSettings()
            case .server: ServerSettingsSection()
            case .about: AboutSettings()
            }
        }
        .listStyle(.sidebar)
        .columnTitle(tab.rawValue)
    }
}

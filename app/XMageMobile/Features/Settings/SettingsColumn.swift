import SwiftUI

struct SettingsColumn: View {
    @Environment(BrowserRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        List(selection: $router.settingsTab) {
            Section {
                ForEach(SettingsTab.allCases) { tab in
                    ColumnRow {
                        Text(tab.rawValue).frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                    }
                    .tag(tab)
                }
            } header: {
                ColumnHeader("Settings")
            }
        }
        .listStyle(.sidebar)
        .columnTitle("Settings")
    }
}

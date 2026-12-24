import SwiftUI

struct SoundPane: View {
    @Environment(ShellRouter.self) private var router
    @AppStorage("muteSounds") private var muteSounds = false
    @AppStorage("muteHaptics") private var muteHaptics = false
    @AppStorage(StayAtTable.settingKey) private var stayAtTable = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle("Sounds", isOn: inverted($muteSounds))
            Toggle("Taps you can feel", isOn: inverted($muteHaptics))
            Toggle(isOn: $stayAtTable) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Stay at the table")
                    Text("Plays quiet room sounds in online games so you stay connected while in other apps, for up to 45 minutes. Uses more battery.")
                        .font(.body(13))
                        .opacity(0.8)
                }
            }
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Your-turn alerts")
                    Text("A note when the table is waiting for you.")
                        .font(.body(13))
                        .opacity(0.8)
                }
                Spacer()
                Button(TurnAlerts.shared.isAllowed ? "On ✓" : "Allow") { router.show(.notificationPrimer) }
                    .buttonStyle(.game(.secondary, size: 15))
                    .disabled(TurnAlerts.shared.isAllowed)
            }
        }
        .font(.body(16, weight: .bold))
        .toggleStyle(.enamel)
    }

    private func inverted(_ value: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { !value.wrappedValue }, set: { value.wrappedValue = !$0 })
    }
}

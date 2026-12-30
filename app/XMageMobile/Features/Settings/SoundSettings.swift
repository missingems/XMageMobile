import SwiftUI

struct SoundSettings: View {
    @AppStorage("muteSounds") private var muteSounds = false
    @AppStorage("muteHaptics") private var muteHaptics = false
    @AppStorage(StayAtTable.settingKey) private var stayAtTable = false

    var body: some View {
        Section {
            Toggle("Sounds", isOn: Binding(get: { !muteSounds }, set: { muteSounds = !$0 }))
            Toggle("Haptics", isOn: Binding(get: { !muteHaptics }, set: { muteHaptics = !$0 }))
        } header: {
            ColumnHeader("Sound & Alerts")
        }
        Section {
            if TurnAlerts.shared.isAllowed {
                LabeledContent("Turn Alerts", value: "On")
            } else {
                Button("Allow Turn Alerts") { Task { await TurnAlerts.shared.request() } }
            }
        }
        Section {
            Toggle("Stay Connected", isOn: $stayAtTable)
        } footer: {
            Text("Keeps you in an online game for up to 45 minutes while you use other apps. Plays quiet sound and uses more battery.")
        }
    }
}

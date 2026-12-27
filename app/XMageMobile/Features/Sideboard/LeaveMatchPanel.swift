import SwiftUI

struct LeaveMatchPanel: View {
    let onStay: () -> Void
    let onLeave: () -> Void

    var body: some View {
        TableModal(onDismiss: onStay) {
            TitledPanel(title: "Leave the Match?", onClose: onStay) {
                VStack(spacing: 14) {
                    Text("Your opponent wins if you stand up now.")
                        .font(.body(16, weight: .semibold))
                    HStack(spacing: 12) {
                        Button("Stay", action: onStay)
                            .buttonStyle(.game(.secondary))
                        Button("Leave Match", action: onLeave)
                            .buttonStyle(.game(.danger))
                    }
                }
            }
            .frame(maxWidth: 400)
        }
    }
}

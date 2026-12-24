import SwiftUI

struct PrimerPanel: View {
    @Environment(ShellRouter.self) private var router

    var body: some View {
        TitledPanel(title: "Shall We Ring You?", onClose: decline) {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    Image(systemName: "bell.and.waves.left.and.right.fill")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(Theme.brassLight)
                        .symbolEffect(.wiggle)
                    Text("Step away while you wait. We’ll ring when the match starts or it’s your move, and at no other time except table chat.")
                        .font(.body(16, weight: .semibold))
                }
                HStack(spacing: 12) {
                    Button("Not Now", action: decline)
                        .buttonStyle(.game(.secondary))
                    Button("Yes, Ring Me") {
                        Task { await TurnAlerts.shared.request() }
                        router.dismiss()
                    }
                    .buttonStyle(.game(.primary))
                }
            }
        }
        .frame(maxWidth: 480)
    }

    private func decline() {
        TurnAlerts.shared.dontAskAgain()
        router.dismiss()
    }
}

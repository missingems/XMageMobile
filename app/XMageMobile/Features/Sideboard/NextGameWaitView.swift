import SwiftUI

struct NextGameWaitView: View {
    let onLeave: () -> Void

    @State private var confirmsLeave = false

    var body: some View {
        ZStack {
            TableModal(dimming: 0.6) {
                TitledPanel(title: "Deck Locked In") {
                    VStack(spacing: 14) {
                        Image(systemName: "hourglass")
                            .font(.system(size: 44, weight: .bold))
                            .foregroundStyle(Theme.brassLight)
                            .symbolEffect(.rotate)
                        Text("The next game starts when everyone is done swapping cards.")
                            .font(.body(16, weight: .semibold))
                            .multilineTextAlignment(.center)
                        Button("Leave Match") { confirmsLeave = true }
                            .buttonStyle(.game(.danger, size: 16))
                    }
                }
                .frame(maxWidth: 420)
            }
            if confirmsLeave {
                LeaveMatchPanel(onStay: { confirmsLeave = false }, onLeave: onLeave)
            }
        }
        .presentationBackground(.clear)
        .interactiveDismissDisabled()
    }
}

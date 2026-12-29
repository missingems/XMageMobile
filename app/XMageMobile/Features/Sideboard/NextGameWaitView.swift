import SwiftUI

struct NextGameWaitView: View {
    let onLeave: () -> Void

    @State private var confirmsLeave = false

    var body: some View {
        GeometryReader { proxy in
            let k = PortalFrame(proxy.size).k
            ZStack {
                PortalVeil(tint: PortalStyle.accent)
                VStack(spacing: 14 * k) {
                    Text("Deck Ready")
                        .font(PortalStyle.font(max(52 * k, 32)))
                        .accessibilityAddTraits(.isHeader)
                    Text("Waiting for your opponent")
                        .font(.system(size: max(17 * k, 14), weight: .medium))
                        .opacity(0.8)
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                        .padding(.vertical, 18 * k)
                    Button("Leave Match") { confirmsLeave = true }
                        .buttonStyle(PortalPill(tone: .dark, height: max(50 * k, 44), width: 190 * k))
                }
                .foregroundStyle(.white)
            }
        }
        .ignoresSafeArea()
        .leaveMatchAlert(isPresented: $confirmsLeave, onLeave: onLeave)
        .presentationBackground(.clear)
        .interactiveDismissDisabled()
    }
}

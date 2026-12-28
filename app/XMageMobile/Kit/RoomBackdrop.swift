import SwiftUI

struct RoomBackdrop: View {
    var dim: Double = 0
    var showsTable = false
    var drift: CGSize = .zero

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                Theme.ink
                RadialGradient(colors: [Theme.slate, Theme.night, Theme.ink],
                               center: .init(x: 0.5 + drift.width * 0.02, y: (showsTable ? 0.62 : 0.4) + drift.height * 0.02),
                               startRadius: 0, endRadius: max(size.width, size.height) * 0.72)
                Color.black.opacity(dim * 0.5)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

import SwiftUI

struct Rivet: View {
    var size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [Theme.brassLight, Theme.brass, Theme.brassDark],
                                 center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.7))
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
    }
}

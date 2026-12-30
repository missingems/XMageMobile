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
                if let wood = TableArt.image("wood") {
                    Image(uiImage: wood)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: size.width * 1.04, height: size.height * 1.04)
                        .offset(x: drift.width * 8, y: drift.height * 8)
                }
                RadialGradient(colors: [.clear, Theme.ink.opacity(0.45), Theme.ink.opacity(0.92)],
                               center: .init(x: 0.5, y: showsTable ? 0.62 : 0.42),
                               startRadius: 0, endRadius: max(size.width, size.height) * 0.7)
                Color.black.opacity(dim * 0.5)
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

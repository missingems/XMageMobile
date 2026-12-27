import SwiftUI

struct RoomBackdrop: View {
    var dim: Double = 0
    var showsTable = false
    var drift: CGSize = .zero

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                LinearGradient(colors: [Theme.night, Theme.ink], startPoint: .top, endPoint: .bottom)
                if let image = TableArt.image("backdrop") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size.width * 1.08, height: size.height * 1.08)
                        .offset(x: drift.width * 6, y: drift.height * 6)
                        .opacity(0.55)
                }
                Bokeh()
                    .frame(width: size.width * 1.12, height: size.height * 1.12)
                    .offset(x: drift.width * 12, y: drift.height * 12)
                RadialGradient(colors: [Theme.ember.opacity(0.30), .clear], center: .init(x: 0.08, y: 0.0),
                               startRadius: 0, endRadius: size.width * 0.7)
                RadialGradient(colors: [Theme.azure.opacity(0.14), .clear], center: .init(x: 1.0, y: 0.2),
                               startRadius: 0, endRadius: size.width * 0.55)
                if showsTable {
                    WoodGrain(seed: 41, light: Theme.walnut, dark: .black)
                        .frame(height: size.height * 0.2)
                        .overlay(alignment: .top) {
                            VStack(spacing: 0) {
                                Theme.brassRim.frame(height: 3)
                                LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom)
                                    .frame(height: 14)
                            }
                        }
                        .overlay(LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom))
                        .shadow(color: .black.opacity(0.7), radius: 16, y: -8)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                RadialGradient(colors: [.clear, .black.opacity(0.55)], center: .center,
                               startRadius: size.height * 0.45, endRadius: size.width * 0.72)
                Color.black.opacity(dim)
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

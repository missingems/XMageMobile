import SwiftUI

struct PanelSurface: View {
    var surface: GamePanel<EmptyView>.Surface = .wood
    var radius: CGFloat = 22
    var seed: UInt64 = 7

    var body: some View {
        NineSlice(name: surface == .wood ? "ui-panel-wood" : "ui-panel-parchment") {
            let shape = RoundedRectangle(cornerRadius: radius)
            ZStack {
                switch surface {
                case .wood: WoodGrain(seed: seed)
                case .parchment: ParchmentGrain(seed: seed)
                }
            }
            .clipShape(shape)
            .overlay { shape.strokeBorder(Color.black.opacity(0.55), lineWidth: 5) }
            .overlay { shape.inset(by: 1.5).strokeBorder(Theme.brassRim, lineWidth: 2.5) }
            .overlay {
                RoundedRectangle(cornerRadius: radius - 7)
                    .strokeBorder((surface == .wood ? Theme.brass : Theme.brassDark).opacity(0.35), lineWidth: 1)
                    .padding(8)
            }
            .overlay(alignment: .topLeading) { Rivet().padding(9) }
            .overlay(alignment: .topTrailing) { Rivet().padding(9) }
            .overlay(alignment: .bottomLeading) { Rivet().padding(9) }
            .overlay(alignment: .bottomTrailing) { Rivet().padding(9) }
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.55), radius: 14, y: 8)
    }
}

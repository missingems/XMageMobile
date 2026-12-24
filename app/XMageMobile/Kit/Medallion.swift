import SwiftUI

struct Medallion: View {
    let emblem: Emblem
    var diameter: CGFloat = 56
    var isEmpty = false

    init(emblem: Emblem, diameter: CGFloat = 56) {
        self.emblem = emblem
        self.diameter = diameter
    }

    init(name: String, diameter: CGFloat = 56) {
        emblem = Emblem.named(name)
        self.diameter = diameter
        isEmpty = name.isEmpty
    }

    var body: some View {
        ZStack {
            Group {
                if isEmpty {
                    ZStack {
                        Circle().fill(Theme.ink.opacity(0.75))
                        Image(systemName: "plus")
                            .font(.system(size: diameter * 0.32, weight: .black))
                            .foregroundStyle(Theme.brass.opacity(0.7))
                    }
                } else {
                    EmblemArt(emblem: emblem).clipShape(.circle)
                }
            }
            .padding(diameter * 0.08)
            if let ring = TableArt.image("ui-medallion"), InsetTable.insets["ui-medallion"] != nil {
                Image(uiImage: ring).resizable()
            } else {
                Circle().strokeBorder(Theme.brassRim, lineWidth: max(2.5, diameter * 0.085))
                Circle().strokeBorder(.black.opacity(0.45), lineWidth: 1).padding(diameter * 0.085)
                Circle().strokeBorder(.black.opacity(0.55), lineWidth: 1)
            }
        }
        .frame(width: diameter, height: diameter)
        .shadow(color: .black.opacity(0.5), radius: diameter * 0.07, y: diameter * 0.05)
        .accessibilityHidden(true)
    }
}

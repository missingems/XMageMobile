import SwiftUI

struct PortraitGrid: View {
    let name: String
    @Binding var selection: Int
    var diameter: CGFloat = 48

    var body: some View {
        let current = Emblem.chosen(selection, for: name)
        LazyVGrid(columns: [GridItem(.adaptive(minimum: diameter + 6), spacing: 6)], spacing: 8) {
            ForEach(Emblem.all) { emblem in
                Button {
                    selection = emblem.id
                    Haptics.tick()
                } label: {
                    Medallion(emblem: emblem, diameter: diameter)
                        .overlay {
                            if emblem == current {
                                Circle()
                                    .strokeBorder(Theme.mint, lineWidth: 3.5)
                                    .shadow(color: Theme.mint, radius: 6)
                                    .padding(-3)
                            }
                        }
                        .scaleEffect(emblem == current ? 1.08 : 1)
                        .animation(.spring(duration: 0.3, bounce: 0.4), value: selection)
                }
                .buttonStyle(.press)
                .accessibilityLabel(emblem.title)
                .accessibilityAddTraits(emblem == current ? .isSelected : [])
            }
        }
        .padding(4)
    }
}

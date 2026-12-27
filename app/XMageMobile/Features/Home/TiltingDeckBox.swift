import SwiftUI

struct TiltingDeckBox: View {
    let id: String
    var width: CGFloat = 130
    var tilt: CGSize = .zero
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var profile: DeckProfile?
    @State private var drag: CGSize = .zero

    var body: some View {
        VStack(spacing: 10) {
            DeckBoxArt(name: DeckShelf.shared.title(id), colors: profile?.colors ?? [], cover: profile?.cover,
                       width: width, isRandom: id.isEmpty)
                .background {
                    RoundedRectangle(cornerRadius: width * 0.09)
                        .fill(Theme.walnutDark)
                        .offset(x: 9, y: 7)
                }
                .rotation3DEffect(.degrees(reduceMotion ? 0 : -14 + tilt.width * 9 + drag.width / 6), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                .rotation3DEffect(.degrees(reduceMotion ? 0 : 4 - tilt.height * 7 - drag.height / 6), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
                .shadow(color: .black.opacity(0.6), radius: 18, x: 8, y: 16)
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { value in
                            drag = CGSize(width: max(-90, min(90, value.translation.width)),
                                          height: max(-90, min(90, value.translation.height)))
                        }
                        .onEnded { _ in
                            withAnimation(.spring(duration: 0.45, bounce: 0.35)) { drag = .zero }
                        }
                )
                .onTapGesture(perform: press)
            Button(action: action) {
                VStack(spacing: 1) {
                    Text(DeckShelf.shared.title(id))
                        .font(.display(17))
                        .foregroundStyle(Theme.parchment)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text("Change deck")
                        .font(.body(13, weight: .bold))
                        .foregroundStyle(Theme.brassLight)
                }
                .frame(maxWidth: width * 1.45)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background {
                    Capsule()
                        .fill(Theme.ink.opacity(0.78))
                        .strokeBorder(Theme.brassDark, lineWidth: 1.5)
                }
            }
            .buttonStyle(.press)
        }
        .deckProfile(id, into: $profile)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your deck, \(DeckShelf.shared.title(id))")
        .accessibilityHint("Change deck")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, action)
    }

    private func press() {
        SoundBox.shared.play(.cardPick)
        Haptics.light()
        action()
    }
}

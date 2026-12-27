import SwiftUI

struct BrassSegments<Value: Hashable>: View {
    let options: [Value]
    @Binding var selection: Value
    var size: CGFloat = 16
    let title: (Value) -> String

    @Namespace private var knob

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { option in
                Button {
                    guard selection != option else { return }
                    SoundBox.shared.play(.buttonUp)
                    Haptics.tick()
                    withAnimation(.spring(duration: 0.3, bounce: 0.25)) { selection = option }
                } label: {
                    Text(title(option))
                        .font(.display(size))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(selection == option ? Theme.walnutDark : Theme.parchment.opacity(0.85))
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background {
                            if selection == option {
                                Capsule()
                                    .fill(LinearGradient(colors: [Theme.brassLight, Theme.brass], startPoint: .top, endPoint: .bottom))
                                    .shadow(color: .black.opacity(0.5), radius: 2, y: 2)
                                    .matchedGeometryEffect(id: "knob", in: knob)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == option ? .isSelected : [])
            }
        }
        .padding(3)
        .background {
            Capsule()
                .fill(Theme.ink.opacity(0.72))
                .strokeBorder(Theme.brassDark, lineWidth: 1.5)
        }
    }
}

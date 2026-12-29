import SwiftUI

struct PortalFanView: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let k = frame.k
        let at = frame.spot(PortalLayout.orb.x, PortalLayout.orb.up)
        let entries = model.fan
        ZStack {
            if model.isFanned {
                Color.black.opacity(0.35)
                    .contentShape(.rect)
                    .onTapGesture { touch.felt() }
                    .accessibilityLabel("Close phases")
                    .transition(.opacity)
                ForEach(Array(entries.enumerated()), id: \.element.id) { i, entry in
                    let t = CGFloat(i) - CGFloat(entries.count - 1) / 2
                    Button {
                        touch.skip(to: entry)
                    } label: {
                        label(entry, k: k)
                    }
                    .buttonStyle(PortalPress())
                    .disabled(entry.isPast || entry.isNow)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Skip to \(entry.title)\(entry.isNow ? ", current phase" : entry.isPast ? ", passed" : "")")
                    .frame(width: 260 * k, alignment: .trailing)
                    .position(x: at.x - 212 * k + t * t * 4 * k, y: at.y + t * 55 * k)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.4, anchor: .trailing).combined(with: .opacity)
                            .combined(with: .offset(x: 70 * k, y: -t * 40 * k))
                            .animation(.spring(duration: 0.4, bounce: 0.25).delay(abs(t) * 0.025)),
                        removal: .opacity.animation(.easeOut(duration: 0.15))))
                }
            }
        }
    }

    private func label(_ entry: PortalFanEntry, k: CGFloat) -> some View {
        HStack(spacing: 0) {
            Text(entry.title)
                .font(PortalStyle.font(max(17 * k, 14)))
                .foregroundStyle(.white)
                .padding(.leading, 14 * k)
                .padding(.trailing, 26 * k)
                .padding(.vertical, 5 * k)
                .background(.black.opacity(0.78), in: .capsule)
                .offset(x: 20 * k)
            ZStack {
                if entry.isNow {
                    Circle().fill(PortalStyle.accent).frame(width: 56 * k, height: 56 * k).blur(radius: 9 * k)
                }
                PortalDie(text: entry.number.map(String.init) ?? "1", tone: entry.mine ? .mine : .theirs, reach: 28 * k)
                    .equatable()
                    .frame(width: 60 * k, height: 54 * k)
            }
            .frame(width: 60 * k, height: 54 * k)
        }
        .fixedSize()
        .contentShape(.rect)
        .opacity(entry.isPast ? 0.38 : 1)
    }
}

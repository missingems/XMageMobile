import SwiftUI

struct PortalFanView: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let k = frame.k
        let at = frame.spot(PortalLayout.orb.x, PortalLayout.orb.up)
        let entries = model.fan
        let ball = PortalBall.orb(k, width: 74)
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
                        label(entry, ball: ball, k: k)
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

    private func label(_ entry: PortalFanEntry, ball: PortalBall, k: CGFloat) -> some View {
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
                Group {
                    if let number = entry.number {
                        PortalScript(text: "\(number)", ball: ball, wide: 0.9, tall: 0.9)
                    } else {
                        Image(systemName: "arrow.right").font(.system(size: 26 * k, weight: .black)).foregroundStyle(.white)
                    }
                }
                .modifier(PortalEngraving(art: "emblem", ball: ball, quiet: entry.isPast ? 1 : entry.isNow ? 0 : 0.45))
                .offset(x: -4 * k, y: 6.7 * k)
            }
            .frame(width: 60 * k, height: 54 * k)
        }
        .fixedSize()
        .contentShape(.rect)
        .opacity(entry.isPast ? 0.38 : 1)
    }
}

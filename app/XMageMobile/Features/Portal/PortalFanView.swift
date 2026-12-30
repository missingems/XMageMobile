import SwiftUI

struct PortalFanView: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let k = frame.k
        let at = frame.spot(PortalLayout.orb.x, PortalLayout.orb.up)
        let middle = at.y + 29 * k
        let entries = model.fan
        let unit = max(k, 0.82)
        ZStack {
            if model.isFanned {
                Color.black.opacity(0.35)
                    .contentShape(.rect)
                    .onTapGesture { touch.felt() }
                    .accessibilityLabel("Close phases")
                    .transition(.opacity)
                PortalLegend(title: "Yield to", isMine: true, size: 14 * unit)
                    .accessibilityAddTraits(.isHeader)
                    .position(x: at.x - 152 * unit, y: middle - (CGFloat(entries.count) / 2 + 0.28) * 47 * unit)
                    .transition(.opacity)
                ForEach(Array(entries.enumerated()), id: \.element.id) { i, entry in
                    let t = CGFloat(i) - CGFloat(entries.count - 1) / 2
                    Button {
                        touch.skip(to: entry)
                    } label: {
                        PortalChoice(entry: entry, unit: unit)
                            .contentShape(.rect)
                    }
                    .buttonStyle(PortalPress())
                    .disabled(entry.isPast || entry.isNow)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(entry.passesTurn ? "" : "Yield to ")\(entry.title)\(entry.isNow ? ", current phase" : entry.isPast ? ", passed" : "")")
                    .position(x: at.x - 152 * unit, y: middle + t * 47 * unit)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.4, anchor: .trailing).combined(with: .opacity)
                            .combined(with: .offset(x: 70 * k, y: -t * 40 * k))
                            .animation(.spring(duration: 0.4, bounce: 0.25).delay(abs(t) * 0.025)),
                        removal: .opacity.animation(.easeOut(duration: 0.15))))
                }
            }
        }
    }
}

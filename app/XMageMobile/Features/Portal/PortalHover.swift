import SwiftUI

struct PortalHover: ViewModifier {
    let item: PortalPieceItem

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        let width = item.width
        let bob = item.isFlying && !reduceMotion && !ProcessInfo.processInfo.isLowPowerModeEnabled ? width * 0.022 : 0
        let phase = Double(item.id.unicodeScalars.reduce(0) { $0 + Int($1.value) } % 63) / 10
        ZStack {
            if item.isFlying {
                RoundedRectangle(cornerRadius: width * 0.05, style: .continuous)
                    .fill(.black.opacity(0.5))
                    .frame(width: width, height: width * PortalStyle.cardRatio * 1.12)
                    .rotationEffect(.degrees(item.tapped ? 7 : 0))
                    .blur(radius: width * 0.045)
                    .offset(x: width * 0.12, y: width * 0.13)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
            TimelineView(.animation(minimumInterval: 1 / 24, paused: bob == 0 || scenePhase != .active)) { time in
                content
                    .scaleEffect(item.lift.scale)
                    .offset(x: item.lift.offset.width, y: item.lift.offset.height + bob * sin(time.date.timeIntervalSinceReferenceDate * 1.65 + phase))
            }
        }
    }
}

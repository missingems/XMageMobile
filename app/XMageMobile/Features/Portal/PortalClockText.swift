import SwiftUI

struct PortalClockText: View {
    let clock: GameClock
    let size: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1, paused: !clock.isRunning)) { _ in
            face(clock.left(at: .now))
        }
    }

    private func face(_ seconds: Int) -> some View {
        let text = GameClock.text(seconds)
        return ZStack {
            Text(text).foregroundStyle(.black.opacity(0.75)).offset(y: -1)
            Text(text).foregroundStyle(.white.opacity(0.35)).offset(y: 1)
            Text(text)
                .foregroundStyle(seconds < 60 ? Color(red: 1, green: 0.5, blue: 0.42) : Color(white: 0.94))
                .shadow(color: .black.opacity(0.9), radius: 3)
        }
        .font(PortalStyle.font(size, strong: false))
        .monospacedDigit()
        .fixedSize()
        .contentTransition(.identity)
        .transaction { $0.animation = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Time left \(text)")
    }
}

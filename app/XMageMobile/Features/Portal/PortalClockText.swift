import SwiftUI

struct PortalClockText: View {
    let clock: GameClock
    let size: CGFloat

    @State private var shown: (clock: GameClock, seconds: Int)?

    var body: some View {
        let seconds = shown?.clock == clock ? shown!.seconds : clock.left(at: .now)
        let text = GameClock.text(seconds)
        ZStack {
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
        .task(id: clock) {
            while !Task.isCancelled, clock.isRunning {
                shown = (clock, clock.left(at: .now))
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}

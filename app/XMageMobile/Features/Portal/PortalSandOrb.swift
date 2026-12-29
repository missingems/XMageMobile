import SwiftUI

struct PortalSandOrb: View {
    let word: String
    let ball: PortalBall
    let since: Date

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var level: CGFloat = 1

    static let span: TimeInterval = 60
    static let turn: TimeInterval = 0.6

    static func level(after elapsed: TimeInterval) -> CGFloat {
        let into = max(elapsed, 0).truncatingRemainder(dividingBy: span + turn)
        return into < span ? 1 - 0.96 * into / span : 1
    }

    var body: some View {
        PortalScript(text: PortalWords.lines(word), ball: ball, wide: 1.06, tall: 0.92, lead: -0.34)
            .modifier(PortalEngraving(art: "emblem", ball: ball, level: level, sand: 1))
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                level = Self.level(after: Date.now.timeIntervalSince(since))
                while !Task.isCancelled {
                    let elapsed = Date.now.timeIntervalSince(since)
                    let into = max(elapsed, 0).truncatingRemainder(dividingBy: Self.span + Self.turn)
                    if into < Self.span {
                        level = Self.level(after: elapsed)
                        try? await Task.sleep(for: .seconds(0.25))
                    } else {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: Self.turn)) { level = 1 }
                        try? await Task.sleep(for: .seconds(Self.span + Self.turn - into + 0.01))
                    }
                }
            }
    }
}

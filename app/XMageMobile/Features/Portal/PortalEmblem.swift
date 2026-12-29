import SwiftUI

struct PortalEmblem: View {
    let model: PortalModel
    let touch: PortalTouch
    let chrome: GameChrome
    let revealed: [RevealedGroup]

    var body: some View {
        let frame = model.frame
        let k = frame.k
        let orb = model.orb
        let ball = PortalBall.orb(k)
        let seat = frame.seat(PortalLayout.orb.x, PortalLayout.orb.up)
        let at = frame.see(seat)
        let glow: Color = orb.tone == .amber ? .orange : orb.tone == .quiet ? .white.opacity(0.5) : PortalStyle.accent
        ZStack {
            PortalEmblemRing(glow: glow, quiet: orb.tone == .quiet, phase: orb.phase, k: k)
                .equatable()
                .position(seat)
                .frame(width: frame.w, height: frame.h)
                .projectionEffect(frame.tilt(13).plane)
                .allowsHitTesting(false)
            Menu {
                TableMenuItems(revealed: revealed, onLog: { chrome.showsLog = true }, onConcede: { chrome.confirmsConcede = true },
                               onReveal: { chrome.reveal($0, in: model) })
            } label: {
                ZStack {
                    if orb.isThinking {
                        PortalSandOrb(word: orb.word, ball: ball, since: model.waitingSince)
                            .transition(.opacity)
                    } else {
                        PortalScript(text: PortalWords.lines(orb.word), ball: ball, wide: 1.06, tall: 0.92, lead: -0.34)
                            .id(orb.word)
                            .modifier(PortalEngraving(art: "emblem", ball: ball, hue: orb.tone == .amber ? 1 : 0,
                                                      quiet: orb.tone == .quiet ? 1 : 0))
                            .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: orb.isThinking)
                .frame(width: ball.size.width, height: ball.size.height)
                .contentShape(.circle)
            } primaryAction: {
                touch.tapOrb()
            }
            .buttonStyle(PortalPress())
            .menuOrder(.fixed)
            .accessibilityLabel([PortalWords.lines(orb.word).replacing("\n", with: " "), orb.phase?.title].compactMap(\.self).joined(separator: ", "))
            .position(at)
        }
    }
}

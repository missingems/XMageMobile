import SwiftUI

struct PortalSeatLayer: View {
    let model: PortalModel
    let touch: PortalTouch

    var body: some View {
        let frame = model.frame
        let k = frame.k
        ZStack {
            if let them = model.them {
                hit(them, size: CGSize(width: 76 * k, height: 66 * k), at: frame.spot(PortalLayout.theirCoin.x, PortalLayout.theirCoin.up))
                stats(them.stats, at: CGPoint(x: frame.w / 2 - 205 * k, y: frame.h / 2 - 240 * k))
            }
            if let me = model.me {
                hit(me, size: CGSize(width: 92 * k, height: 92 * k), at: frame.spot(PortalLayout.myCoin.x, PortalLayout.myCoin.up))
                stats(me.stats, at: CGPoint(x: frame.w / 2 - 232 * k, y: frame.h / 2 + 245 * k))
            }
            if let named = model.named, let seat = [model.them, model.me].compactMap(\.self).first(where: { $0.id == named }),
               let spot = model.spots[named] {
                PortalNameTag(name: seat.name, k: k)
                    .fixedSize()
                    .frame(width: 200 * k, alignment: .leading)
                    .position(x: spot.x + 236 * k, y: spot.y)
                    .transition(.opacity.combined(with: .offset(x: -8)))
                    .allowsHitTesting(false)
            }
        }
    }

    private func hit(_ seat: PortalSeatItem, size: CGSize, at point: CGPoint) -> some View {
        Color.clear
            .frame(width: size.width, height: size.height)
            .contentShape(.circle)
            .onTapGesture { touch.tap(.seat(seat.id)) }
            .accessibilityElement()
            .accessibilityLabel("\(seat.mine ? "You" : seat.name), \(seat.life) life, \(seat.handCount) cards in hand\(seat.isActive ? ", taking a turn" : "")\(seat.isLegal ? ", can be chosen" : "")")
            .accessibilityAddTraits(.isButton)
            .position(point)
    }

    @ViewBuilder private func stats(_ stats: [PlayerStat], at point: CGPoint) -> some View {
        if !stats.isEmpty {
            HStack(spacing: 2) {
                ForEach(stats) { stat in
                    StatChip(symbol: stat.symbol, text: stat.text, fill: stat.fill, size: 10 * model.frame.k)
                        .accessibilityLabel(stat.label)
                }
            }
            .fixedSize()
            .position(point)
            .allowsHitTesting(false)
        }
    }
}

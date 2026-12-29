import SwiftUI

struct PortalCoin: View, Equatable {
    let seat: PortalSeatItem
    let active: Bool
    let size: CGFloat

    static func == (a: PortalCoin, b: PortalCoin) -> Bool {
        a.seat.id == b.seat.id && a.seat.name == b.seat.name && a.seat.colors == b.seat.colors && a.seat.art == b.seat.art
            && a.seat.isLegal == b.seat.isLegal && a.active == b.active && a.size == b.size
    }

    private var tones: [Color] {
        let found = seat.colors.map(ManaIdentity.color)
        if found.isEmpty { return [Theme.slate, Theme.night] }
        return found.count == 1 ? [found[0], found[0].mix(with: .black, by: 0.45)] : found
    }

    var body: some View {
        face
            .frame(width: size, height: size)
            .clipShape(.circle)
            .overlay { Circle().stroke(.black.opacity(0.75), lineWidth: size * 0.09).blur(radius: size * 0.04).clipShape(.circle) }
            .overlay { Circle().fill(LinearGradient(colors: [.white.opacity(0.28), .clear, .black.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)) }
            .overlay {
                if seat.isLegal || active {
                    Circle()
                        .inset(by: -size * 0.12)
                        .stroke(seat.isLegal ? PortalStyle.accent : .white.opacity(0.9), lineWidth: seat.isLegal ? 5 : 3)
                        .shadow(color: seat.isLegal ? PortalStyle.accent : .white, radius: 6)
                }
            }
    }

    @ViewBuilder private var face: some View {
        if let art = seat.art {
            PortalCardImage(art: art, width: size / 0.846)
                .offset(y: size / 0.846 * PortalStyle.cardRatio * 0.165)
        } else {
            ZStack {
                Circle().fill(LinearGradient(colors: tones, startPoint: .topLeading, endPoint: .bottomTrailing))
                Text(String(seat.name.prefix(1)).uppercased())
                    .font(PortalStyle.font(size * 0.46))
                    .foregroundStyle(Theme.paper)
            }
        }
    }
}

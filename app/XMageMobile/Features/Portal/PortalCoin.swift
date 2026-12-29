import SwiftUI

struct PortalCoin: View, Equatable {
    let seat: PortalSeatItem
    let active: Bool
    let size: CGFloat

    static func == (a: PortalCoin, b: PortalCoin) -> Bool {
        a.seat.id == b.seat.id && a.seat.name == b.seat.name && a.seat.colors == b.seat.colors && a.seat.art == b.seat.art
            && a.seat.isLegal == b.seat.isLegal && a.active == b.active && a.size == b.size
    }

    private var glow: Color {
        seat.isLegal || seat.mine ? PortalStyle.accent : PortalStyle.danger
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
                        .inset(by: -size * 0.1)
                        .stroke(seat.isLegal ? PortalStyle.accent : .white, lineWidth: size * 0.065)
                        .shadow(color: glow, radius: size * 0.05)
                        .shadow(color: glow, radius: size * 0.16)
                        .shadow(color: glow, radius: size * 0.16)
                        .transition(.scale(scale: 1.7).combined(with: .opacity))
                }
            }
            .brightness(active || seat.isLegal ? 0 : -0.22)
            .saturation(active || seat.isLegal ? 1 : 0.6)
            .animation(.spring(duration: 0.55, bounce: 0.2), value: active)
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

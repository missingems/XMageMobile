import SwiftUI

struct PortalManaOrbs: View {
    let kinds: [PortalMana]
    let size: CGFloat

    var body: some View {
        HStack(spacing: -size * 0.12) {
            ForEach(kinds, id: \.self) { mana in
                Circle()
                    .fill(mana.tint)
                    .overlay {
                        if mana == .black {
                            PortalSkull()
                                .fill(.black.opacity(0.85), style: FillStyle(eoFill: true))
                                .frame(width: size * 0.58, height: size * 0.62)
                        } else {
                            Image(systemName: mana.symbol)
                                .font(.system(size: size * 0.56, weight: .bold))
                                .foregroundStyle(.black.opacity(0.85))
                        }
                    }
                    .overlay { Circle().stroke(.black.opacity(0.85), lineWidth: size * 0.07) }
                    .frame(width: size, height: size)
            }
        }
        .background { Capsule().fill(.black.opacity(0.01)).shadow(color: .black.opacity(0.5), radius: 4, y: 2) }
    }
}

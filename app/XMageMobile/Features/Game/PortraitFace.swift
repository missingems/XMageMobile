import SwiftUI

struct PortraitFace: View {
    let player: Player
    let colors: [String]
    let size: CGFloat
    let isSelectable: Bool
    let isActive: Bool

    private var tones: [Color] {
        let found = colors.map(ManaIdentity.color)
        if found.isEmpty { return [Theme.slate, Theme.night] }
        return found.count == 1 ? [found[0], found[0].mix(with: .black, by: 0.45)] : found
    }

    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: tones, startPoint: .topLeading, endPoint: .bottomTrailing))
            Text(String(player.name.prefix(1)).uppercased())
                .font(.display(size * 0.46))
                .foregroundStyle(Theme.paper)
            Circle().strokeBorder(Theme.paper.opacity(0.85), lineWidth: max(2, size * 0.045))
        }
        .frame(width: size, height: size)
        .overlay {
            if isSelectable {
                Circle().stroke(Theme.azure, lineWidth: 5).padding(-4)
                    .shadow(color: Theme.azure, radius: 8)
                Circle().stroke(Theme.azure.opacity(0.6), lineWidth: 6).padding(-10)
                    .phaseAnimator([1.0, 0.2]) { view, opacity in view.opacity(opacity) } animation: { _ in .easeInOut(duration: 0.6) }
            } else if isActive {
                Circle().stroke(Theme.accent, lineWidth: 3).padding(-3)
            }
        }
        .shadow(color: isActive ? Theme.accent.opacity(0.8) : .black.opacity(0.5), radius: isActive ? 8 : 4, y: 2)
    }
}

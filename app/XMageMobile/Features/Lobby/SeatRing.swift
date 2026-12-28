import SwiftUI

struct SeatRing: View {
    let seats: [OnlineSeat]
    var diameter: CGFloat = 92
    var showsNames = false

    var body: some View {
        let chair = diameter * (showsNames ? 0.25 : 0.36)
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Theme.slateLight, Theme.slate], center: .center, startRadius: 0, endRadius: diameter * 0.35))
                .overlay { Circle().strokeBorder(Theme.panel, lineWidth: diameter * 0.055) }
                .overlay { Circle().strokeBorder(Theme.edge, lineWidth: 1) }
                .frame(width: diameter * 0.66, height: diameter * 0.66)
                .shadow(color: .black.opacity(0.5), radius: 5, y: 4)
            ForEach(Array(seats.enumerated()), id: \.offset) { index, seat in
                let angle = Double(index) / Double(max(1, seats.count)) * 2 * .pi + .pi / 2
                VStack(spacing: 1) {
                    Medallion(name: seat.name, diameter: chair)
                    if showsNames {
                        Text(seat.isOpen ? "Open" : seat.name)
                            .font(.body(13, weight: .bold))
                            .foregroundStyle(seat.isOpen ? Theme.gold : Theme.paper)
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .background(Theme.ink.opacity(0.85), in: .capsule)
                            .frame(maxWidth: diameter * 0.42)
                    }
                }
                .offset(x: cos(angle) * diameter * 0.37, y: sin(angle) * diameter * 0.37)
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement()
        .accessibilityLabel("\(seats.filter { !$0.isOpen }.count) of \(seats.count) seats taken")
    }
}

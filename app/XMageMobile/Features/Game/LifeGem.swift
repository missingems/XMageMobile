import SwiftUI

struct LifeGem: View {
    let life: Int
    let size: CGFloat

    var body: some View {
        Text(life, format: .number)
            .font(.display(size))
            .monospacedDigit()
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.5), radius: 0, y: 1.5)
            .contentTransition(.numericText(value: Double(life)))
            .animation(.snappy, value: life)
            .padding(.horizontal, size * 0.3)
            .frame(minWidth: size * 1.5, minHeight: size * 1.25)
            .background {
                Capsule()
                    .fill((life <= 5 ? Theme.rose : Color(red: 0.72, green: 0.17, blue: 0.24)).gradient)
                    .strokeBorder(Theme.brassLight.gradient, lineWidth: 2)
            }
    }
}

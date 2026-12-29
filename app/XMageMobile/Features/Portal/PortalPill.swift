import SwiftUI

struct PortalPill: ButtonStyle {
    enum Tone {
        case blue, amber, dark, red

        var colors: [Color] {
            switch self {
            case .blue: [Color(red: 0.36, green: 0.72, blue: 1), Color(red: 0.05, green: 0.34, blue: 0.84)]
            case .amber: [Color(red: 1, green: 0.74, blue: 0.28), Color(red: 0.86, green: 0.38, blue: 0.03)]
            case .dark: [Color(red: 0.30, green: 0.33, blue: 0.41), Color(red: 0.13, green: 0.15, blue: 0.20)]
            case .red: [Color(red: 0.98, green: 0.36, blue: 0.32), Color(red: 0.62, green: 0.08, blue: 0.08)]
            }
        }

        var glow: Color {
            switch self {
            case .blue: PortalStyle.accent
            case .amber: .orange
            case .dark, .red: .clear
            }
        }
    }

    let tone: Tone
    let height: CGFloat
    var width: CGFloat?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(PortalStyle.font(height * 0.42))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 1, y: 1)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, height * 0.4)
            .frame(width: width, height: height)
            .background {
                Capsule()
                    .fill(LinearGradient(colors: tone.colors, startPoint: .top, endPoint: .bottom))
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.75), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom),
                                  lineWidth: 1.5)
                    .shadow(color: tone.glow.opacity(0.7), radius: height * 0.2)
                    .shadow(color: .black.opacity(0.5), radius: height * 0.1, y: height * 0.08)
            }
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .brightness(configuration.isPressed ? -0.08 : 0)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

import SwiftUI

struct PortalCaption: View {
    let model: PortalModel

    var body: some View {
        if let cost {
            HStack(spacing: 6) {
                Text("Pay")
                    .font(PortalStyle.font(max(15 * model.frame.k, 12), strong: false))
                    .foregroundStyle(.white)
                ManaCostView(cost: cost, size: max(16 * model.frame.k, 13))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(.black.opacity(0.72), in: .capsule)
            .fixedSize()
            .position(model.frame.spot(-84, 122))
            .allowsHitTesting(false)
            .accessibilityElement(children: .combine)
        } else if let text {
            Text(text)
                .font(PortalStyle.font(max(15 * model.frame.k, 12), strong: false))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(.black.opacity(0.72), in: .capsule)
                .frame(maxWidth: model.frame.w * 0.46)
                .position(model.frame.spot(model.stack.isEmpty ? 0 : -84, 122))
                .allowsHitTesting(false)
        }
    }

    private var cost: String? {
        guard let prompt = model.prompt, prompt.kind == .mana || prompt.kind == .xmana,
              !ManaSymbol.symbols(in: prompt.message).isEmpty else { return nil }
        return prompt.message
    }

    private var text: String? {
        guard model.orb.tap != .openFan, let prompt = model.prompt else { return nil }
        switch model.mode {
        case .priority, .attack, .block: return nil
        default:
            guard !prompt.needsSheet else { return nil }
            return prompt.message.isEmpty ? nil : prompt.message
        }
    }
}

import SwiftUI

extension View {
    func portalOutline(_ color: Color?, radius: CGFloat, line: CGFloat = 2.5) -> some View {
        overlay {
            if let color {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .inset(by: -line / 2)
                    .stroke(color, lineWidth: line)
                    .allowsHitTesting(false)
            }
        }
    }

    func portalShadow(radius: CGFloat, shadow: CGFloat, y: CGFloat) -> some View {
        background {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(.black)
                .shadow(color: .black.opacity(0.4), radius: shadow, y: y)
        }
    }

    func portalGestures(_ target: PortalTarget, touch: PortalTouch) -> some View {
        modifier(PortalGestures(target: target, touch: touch))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { touch.tap(target) }
        .accessibilityAction(named: "Show card") { touch.show(target) }
    }
}

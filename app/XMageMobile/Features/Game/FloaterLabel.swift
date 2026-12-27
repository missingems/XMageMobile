import SwiftUI

struct FloaterLabel: View {
    let floater: Floater
    let unit: CGFloat

    @State private var popped = false
    @State private var risen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(floater.text)
            .font(.display(floater.size * unit))
            .foregroundStyle(floater.color)
            .shadow(color: Theme.ink, radius: 0, x: 1.5, y: 1.5)
            .shadow(color: Theme.ink, radius: 0, x: -1.5, y: -1.5)
            .shadow(color: .black.opacity(0.6), radius: 3, y: 2)
            .scaleEffect(popped ? 1 : 1.7)
            .offset(y: risen && !reduceMotion ? -30 : 0)
            .opacity(risen ? 0 : 1)
            .position(floater.point)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.snappy(duration: 0.22)) { popped = true }
                withAnimation(.easeIn(duration: 0.45).delay(0.7)) { risen = true }
            }
    }
}

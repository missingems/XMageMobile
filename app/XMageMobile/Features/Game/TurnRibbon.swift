import SwiftUI

struct TurnRibbon: View {
    let call: TurnCall
    let unit: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            Text(call.mine ? "Your Turn" : "\(call.name)’s Turn")
                .font(.display(34 * unit))
            Text("Turn \(call.number)")
                .font(.display(14 * unit))
                .opacity(0.8)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.6), radius: 0, y: 2)
        .padding(.horizontal, 70 * unit)
        .padding(.vertical, 10 * unit)
        .background {
            ZStack {
                if let image = TableArt.image("ui-ribbon") {
                    Image(uiImage: image)
                        .resizable()
                        .saturation(call.mine ? 1 : 0.55)
                } else {
                    HUDPlate(fill: call.mine ? Theme.ember : Theme.rose, radius: 14)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

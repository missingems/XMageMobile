import SwiftUI

struct Seats: View {
    let taken: Int
    let total: Int

    var body: some View {
        HStack(spacing: -6) {
            ForEach(0..<total, id: \.self) { seat in
                person
                    .foregroundStyle(seat >= total - taken ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                    .background { outline.blendMode(.destinationOut) }
                    .zIndex(Double(seat))
            }
        }
        .compositingGroup()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(taken) of \(total) players")
    }

    private var person: some View {
        Image(systemName: "person.fill").font(.body)
    }

    private var outline: some View {
        ZStack {
            ForEach(0..<12, id: \.self) { step in
                let angle = Double(step) * .pi / 6
                person.offset(x: cos(angle) * 1.75, y: sin(angle) * 1.75)
            }
        }
        .foregroundStyle(.black)
    }
}

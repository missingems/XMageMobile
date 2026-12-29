import SwiftUI

enum PortalDigits {
    static let sheet: Image = {
        let cell: CGFloat = 72
        let sheet = Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(0..<4, id: \.self) { row in
                GridRow {
                    ForEach(0..<5, id: \.self) { column in
                        let number = row * 5 + column + 1
                        Text(number == 6 || number == 9 ? "\(number)." : "\(number)")
                            .font(PortalStyle.font(cell * 0.56))
                            .foregroundStyle(.white)
                            .frame(width: cell, height: cell)
                    }
                }
            }
        }
        let renderer = ImageRenderer(content: sheet)
        renderer.scale = 1
        return Image(uiImage: renderer.uiImage ?? UIImage())
    }()
}

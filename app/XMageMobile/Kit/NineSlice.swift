import SwiftUI

struct NineSlice<Fallback: View>: View {
    let name: String
    @ViewBuilder var fallback: Fallback

    var body: some View {
        if let insets = InsetTable.insets[name], let image = TableArt.image(name) {
            GeometryReader { proxy in
                let size = proxy.size
                let fit = min(1, size.height / (insets.top + insets.bottom + 4), size.width / (insets.leading + insets.trailing + 4))
                Image(uiImage: image)
                    .resizable(capInsets: insets, resizingMode: .stretch)
                    .frame(width: size.width / max(fit, 0.05), height: size.height / max(fit, 0.05))
                    .scaleEffect(max(fit, 0.05), anchor: .topLeading)
            }
        } else {
            fallback
        }
    }
}

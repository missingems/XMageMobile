import SwiftUI

struct NineSlice<Fallback: View>: View {
    let name: String
    @ViewBuilder var fallback: Fallback

    var body: some View {
        if let insets = InsetTable.insets[name], let image = TableArt.image(name) {
            Image(uiImage: image)
                .resizable(capInsets: insets, resizingMode: .stretch)
        } else {
            fallback
        }
    }
}

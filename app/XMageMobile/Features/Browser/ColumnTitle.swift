import SwiftUI

struct ColumnTitle: ViewModifier {
    let title: String

    @Environment(\.horizontalSizeClass) private var size

    func body(content: Content) -> some View {
        content
            .navigationTitle(size == .regular ? "" : title)
            .toolbarTitleDisplayMode(.inline)
    }
}

extension View {
    func columnTitle(_ title: String) -> some View {
        modifier(ColumnTitle(title: title))
    }
}

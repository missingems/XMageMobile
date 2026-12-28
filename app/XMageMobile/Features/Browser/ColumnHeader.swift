import SwiftUI

struct ColumnHeader: View {
    let title: String

    @Environment(\.horizontalSizeClass) private var size

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        if size == .regular { Text(title) }
    }
}

import SwiftUI

struct BrowserColumns: View {
    private static let width: CGFloat = 308

    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router

    var body: some View {
        let columns = router.columns(seatedAt: store.waitingTable?.id)
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(Array(columns.enumerated()), id: \.offset) { index, column in
                        HStack(spacing: 0) {
                            BrowserColumnView(column: column)
                                .contentMargins(.horizontal, 10, for: .scrollContent)
                                .frame(width: Self.width)
                            Divider().ignoresSafeArea()
                        }
                        .id(index)
                        .transition(.opacity)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollEdgeEffectHidden(true, for: .all)
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .background(Color(.secondarySystemBackground), ignoresSafeAreaEdges: .all)
            .background { if router.place?.showsTables == true, router.sheet == nil { TableKeys() } }
            .task(id: columns.count) {
                try? await Task.sleep(for: .milliseconds(50))
                withAnimation(.smooth(duration: 0.35)) { proxy.scrollTo(columns.count - 1, anchor: .trailing) }
            }
        }
    }
}

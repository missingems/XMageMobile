import SwiftUI

extension TableViewport {
    init(proxy: GeometryProxy, insets: EdgeInsets) {
        var fold: CGRect?
        var cameras: [CGRect] = []
        if #available(iOS 27.1, *) {
            fold = proxy.reservedRegions(kind: .division, layoutDirectionBehavior: .fixed)
                .first { $0.isActive && !$0.frame.isEmpty }?.frame
            cameras = proxy.reservedRegions(kind: .occlusion, layoutDirectionBehavior: .fixed)
                .filter { $0.isActive && !$0.frame.isEmpty }
                .map(\.frame)
        }
        self.init(size: CGSize(width: proxy.size.width, height: proxy.size.height),
                  insetTop: 0, insetLeading: insets.leading, insetBottom: 0, insetTrailing: insets.trailing, fold: fold, occlusions: cameras)
    }

    static var debugShape: CGSize? {
        #if DEBUG
        let parts = UserDefaults.standard.string(forKey: "tableShape")?.split(separator: "x").compactMap { Double($0) }
        if let parts, parts.count == 2 { return CGSize(width: parts[0], height: parts[1]) }
        #endif
        return nil
    }

    func applyingDebugShape() -> TableViewport {
        guard Self.debugShape != nil else { return self }
        var copy = self
        copy.insetLeading = 0
        copy.insetTrailing = 0
        copy.fold = nil
        copy.occlusions = []
        return copy
    }
}

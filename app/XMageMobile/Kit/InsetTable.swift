import SwiftUI

nonisolated enum InsetTable {
    static let insets: [String: EdgeInsets] = load()

    private static func load() -> [String: EdgeInsets] {
        guard let url = Bundle.main.url(forResource: "ui-insets", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        let table = (root["ui"] as? [String: Any]) ?? root
        var result: [String: EdgeInsets] = [:]
        for (name, value) in table {
            var sides: [Double] = []
            if let list = value as? [Double], list.count == 4 {
                sides = list
            } else if let named = value as? [String: Double] {
                sides = [named["top"] ?? 0, named["left"] ?? named["leading"] ?? 0,
                         named["bottom"] ?? 0, named["right"] ?? named["trailing"] ?? 0]
            } else if let all = value as? Double {
                sides = [all, all, all, all]
            }
            guard sides.count == 4 else { continue }
            let key = name.hasSuffix(".png") ? String(name.dropLast(4)) : name
            result[key] = EdgeInsets(top: sides[0] / 3, leading: sides[1] / 3, bottom: sides[2] / 3, trailing: sides[3] / 3)
        }
        return result
    }
}

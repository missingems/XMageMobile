import Foundation

nonisolated enum PortalWords {
    static func lines(_ text: String) -> String {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.count > 1 else { return words.first ?? "" }
        let splits = (1..<words.count).map { index in
            [words[..<index].joined(separator: " "), words[index...].joined(separator: " ")]
        }
        let best = splits.min { a, b in a.map(\.count).max()! < b.map(\.count).max()! }!
        return best.joined(separator: "\n")
    }
}

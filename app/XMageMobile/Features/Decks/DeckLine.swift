import Foundation

nonisolated struct DeckLine: Hashable, Sendable, Identifiable {
    enum Section: Int, Sendable, Comparable {
        case commander, main, side

        static func < (lhs: Section, rhs: Section) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    var count: Int
    var name: String
    var set: String?
    var number: String?
    var section: Section = .main

    var id: String { "\(section.rawValue)/\(set ?? "")/\(number ?? "")/\(name)" }

    var frontName: String {
        (name.components(separatedBy: " // ").first ?? name).trimmingCharacters(in: .whitespaces)
    }

    var dck: String {
        let printing = if let set, let number { " [\(set):\(number)]" } else { "" }
        return "\(section == .main ? "" : "SB: ")\(count)\(printing) \(name)"
    }
}

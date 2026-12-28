import Foundation

nonisolated struct DeckList: Hashable, Sendable {
    var name: String
    var lines: [DeckLine]
    var problems: [DeckProblem] = []

    var commanders: [DeckLine] { lines.filter { $0.section == .commander } }
    var main: [DeckLine] { lines.filter { $0.section == .main } }
    var side: [DeckLine] { lines.filter { $0.section == .side } }
    var count: Int { lines.filter { $0.section != .side }.reduce(0) { $0 + $1.count } }
    var needsCommander: Bool { commanders.isEmpty && (99...101).contains(count) }

    var hasOpenSize: Bool { lines.contains { $0.section != .main && $0.frontName == "Whtz, the Bibliophile" } }

    var dck: String {
        (["NAME:\(name)"] + lines.map(\.dck)).joined(separator: "\n")
    }

    mutating func makeCommander(_ lineName: String) {
        guard let index = lines.firstIndex(where: { $0.name == lineName && $0.section != .commander }) else { return }
        if lines[index].count > 1 {
            var copy = lines[index]
            lines[index].count -= 1
            copy.count = 1
            copy.section = .commander
            lines.append(copy)
        } else {
            lines[index].section = .commander
        }
    }
}

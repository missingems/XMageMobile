import Foundation

nonisolated enum DeckParser {
    static func parse(_ text: String, name fallback: String) -> DeckList {
        var deck = DeckList(name: fallback, lines: [])
        var section = DeckLine.Section.main
        var sawCards = false
        var blankAfterMain = false
        var hasHeaders = false

        for raw in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            var line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty {
                if sawCards, section == .main { blankAfterMain = true }
                continue
            }
            if line.hasPrefix("NAME:") {
                deck.name = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
                continue
            }
            if line.hasPrefix("LAYOUT") || line.hasPrefix("AUTHOR:") || line.hasPrefix("//") || line.hasPrefix("#") { continue }
            if let name = line.firstMatch(of: /^Name\s+(.+)$/) {
                deck.name = String(name.1)
                continue
            }
            if line == "About" { continue }
            if let header = header(line) {
                section = header
                hasHeaders = true
                blankAfterMain = false
                continue
            }

            var lineSection = section
            if line.hasPrefix("SB:") {
                lineSection = .side
                line = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            } else if blankAfterMain, !hasHeaders {
                lineSection = .side
            }
            if line.localizedCaseInsensitiveContains("[Commander") || line.hasSuffix("*CMDR*") {
                lineSection = .commander
            }
            if line.localizedCaseInsensitiveContains("[Maybeboard") { continue }

            guard let card = card(line, section: lineSection) else {
                deck.problems.append(DeckProblem(line: line, reason: reason(line)))
                continue
            }
            sawCards = true
            if let index = deck.lines.firstIndex(where: { $0.id == card.id }) {
                deck.lines[index].count += card.count
            } else {
                deck.lines.append(card)
            }
        }
        promoteSideboardCommander(&deck)
        return deck
    }

    private static func header(_ line: String) -> DeckLine.Section? {
        let word = line.lowercased().replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: "\\s*\\(\\d+\\)$", with: "", options: .regularExpression)
        switch word {
        case "deck", "mainboard", "main", "maindeck": return .main
        case "sideboard", "companion": return .side
        case "commander", "commanders": return .commander
        default: return nil
        }
    }

    private static func card(_ line: String, section: DeckLine.Section) -> DeckLine? {
        if let match = line.firstMatch(of: /^(\d+)\s*[xX]?\s+\[([A-Za-z0-9_]+):([^\]\s]+)\]\s*(.+)$/),
           let count = Int(match.1), count > 0 {
            return DeckLine(count: count, name: String(match.4), set: String(match.2), number: String(match.3), section: section)
        }
        guard let match = line.firstMatch(of: /^(\d+)\s*[xX]?\s+(.+)$/), let count = Int(match.1), count > 0 else { return nil }
        var rest = String(match.2)
        rest = rest.replacingOccurrences(of: "\\s*\\^.*\\^", with: "", options: .regularExpression)
        rest = rest.replacingOccurrences(of: "\\s*\\[[^\\]]*\\]", with: "", options: .regularExpression)
        rest = rest.replacingOccurrences(of: "\\s*\\*[A-Za-z]+\\*", with: "", options: .regularExpression)
        var set: String?
        var number: String?
        if let printing = rest.firstMatch(of: /\s+\(([A-Za-z0-9_]{2,6})\)(\s+([A-Za-z0-9\-★†]+))?\s*$/) {
            set = String(printing.1).uppercased()
            number = printing.3.map(String.init)
            rest = String(rest[..<printing.range.lowerBound])
        }
        rest = rest.trimmingCharacters(in: .whitespaces)
        guard rest.contains(where: \.isLetter) else { return nil }
        if number == nil { set = nil }
        return DeckLine(count: count, name: rest, set: set, number: number, section: section)
    }

    private static func reason(_ line: String) -> String {
        if line.first?.isNumber != true { return "Start the line with how many copies, like “4 \(line)”." }
        if line.firstMatch(of: /^0\s/) != nil { return "Zero copies, so there’s nothing to add." }
        return "There’s a number here but no card name."
    }

    private static func promoteSideboardCommander(_ deck: inout DeckList) {
        let side = deck.side
        guard deck.commanders.isEmpty, (1...3).contains(side.count), side.allSatisfy({ $0.count == 1 }),
              (100...101).contains(deck.count + side.count) || (deck.hasOpenSize && deck.count >= 99) else { return }
        for line in side {
            if let index = deck.lines.firstIndex(where: { $0.id == line.id }) {
                deck.lines[index].section = .commander
            }
        }
    }
}

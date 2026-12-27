import Foundation

nonisolated enum RulePart: Equatable, Sendable {
    case text(String)
    case symbol(String)

    static func parse(_ raw: String, subject: String? = nil) -> [RulePart] {
        var text = raw
        text = text.replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "\\s*\\[[0-9a-fA-F]{3,}(-[0-9a-fA-F]+)*\\]", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "{this}", with: subject ?? "this")
        text = text.replacingOccurrences(of: "{source}", with: subject ?? "this")

        var parts: [RulePart] = []
        var buffer = ""
        var index = text.startIndex
        while index < text.endIndex {
            if text[index] == "{", let close = text[index...].firstIndex(of: "}") {
                let token = String(text[text.index(after: index)..<close])
                if token.count <= 5, !token.isEmpty, !token.contains(" ") {
                    if !buffer.isEmpty { parts.append(.text(buffer)) }
                    buffer = ""
                    parts.append(.symbol(token))
                } else {
                    buffer += token
                }
                index = text.index(after: close)
                continue
            }
            if text[index] != "{" && text[index] != "}" { buffer.append(text[index]) }
            index = text.index(after: index)
        }
        if !buffer.isEmpty { parts.append(.text(buffer)) }
        return parts
    }
}

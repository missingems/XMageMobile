import SwiftUI

struct RuleText: View {
    let raw: String
    var size: CGFloat = 16
    var subject: String?

    init(_ raw: String, size: CGFloat = 16, subject: String? = nil) {
        self.raw = raw
        self.size = size
        self.subject = subject
    }

    var body: some View {
        composed
            .font(.body(size))
            .accessibilityLabel(spoken)
    }

    private var composed: Text {
        RulePart.parse(raw, subject: subject).reduce(Text(verbatim: "")) { result, part in
            switch part {
            case let .text(text):
                Text("\(result)\(Text(verbatim: text))")
            case let .symbol(token):
                Text("\(result)\(Text(GemImages.image(token, size: size * 1.05)).baselineOffset(-size * 0.17))")
            }
        }
    }

    private var spoken: String {
        RulePart.parse(raw, subject: subject).map { part in
            switch part {
            case let .text(text): text
            case let .symbol(token): " \(ManaColor(rawValue: token)?.title ?? (token == "T" ? "Tap" : token)) "
            }
        }.joined()
    }
}

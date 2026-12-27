import SwiftUI

struct ChoiceBoard: View {
    let choices: [PromptChoice]
    let isAbility: Bool
    var onSkip: (() -> Void)?
    let onChoose: (PromptChoice) -> Void

    @State private var query = ""

    private var filtered: [PromptChoice] {
        query.isEmpty ? choices : choices.filter { $0.label.localizedStandardContains(query) }
    }

    var body: some View {
        VStack(spacing: 8) {
            if choices.count > 8 {
                ParchmentField(prompt: "Search \(choices.count) choices", text: $query, symbol: "magnifyingglass")
            }
            FittingScroll {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(filtered) { choice in
                        Button {
                            onChoose(choice)
                        } label: {
                            RuleText(choice.label, size: 16)
                                .fontWeight(.bold)
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(isAbility ? .leading : .center)
                                .frame(maxWidth: .infinity, alignment: isAbility ? .leading : .center)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .frame(minHeight: 48)
                                .background {
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Theme.parchment)
                                        .strokeBorder(Theme.brass, lineWidth: 2.5)
                                        .shadow(color: .black.opacity(0.45), radius: 3, y: 3)
                                }
                        }
                        .buttonStyle(.press)
                    }
                }
                .padding(.bottom, 4)
            }
            if let onSkip {
                Button("Skip", action: onSkip)
                    .buttonStyle(.game(.secondary, size: 15))
            }
        }
    }

    private var columns: [GridItem] {
        let wide = isAbility || choices.contains { $0.label.count > 28 }
        return wide ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 150), spacing: 8)]
    }
}

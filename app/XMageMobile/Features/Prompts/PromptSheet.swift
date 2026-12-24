import SwiftUI

struct PromptSheet: View {
    let prompt: Prompt

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        PromptBoard(prompt: prompt) { dismiss() }
            .presentationBackground(.clear)
            .presentationDetents([.large])
    }
}

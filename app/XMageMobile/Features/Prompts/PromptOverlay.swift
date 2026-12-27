import SwiftUI

struct PromptOverlay: View {
    @Environment(GameStore.self) private var store
    @State private var minimised: UUID?

    var body: some View {
        if let prompt = store.prompt, prompt.kind == .ask, store.game != nil, minimised != prompt.id {
            if prompt.isMulligan {
                MulliganScreen(prompt: prompt) { minimised = prompt.id }
                    .id(prompt.id)
                    .transition(.opacity)
            } else {
                AskBoard(prompt: prompt) { minimised = prompt.id }
                    .id(prompt.id)
            }
        }
    }
}

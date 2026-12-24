extension Prompt {
    nonisolated var isMulligan: Bool {
        kind == .ask && message.hasPrefix("Mulligan")
    }
}

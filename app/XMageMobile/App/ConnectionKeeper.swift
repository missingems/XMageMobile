import Foundation

@MainActor
final class ConnectionKeeper {
    static let shared = ConnectionKeeper()

    private var attempts = 0
    private var retry: Task<Void, Never>?

    func connectIfNeeded(_ store: GameStore) {
        guard !store.isInGame, PlayerProfile.hasName else { return }
        switch store.phase {
        case .idle, .failed: store.connect(PlayerProfile.serverSettings)
        default: break
        }
    }

    func restart(_ store: GameStore) {
        guard !store.isInGame else { return }
        attempts = 0
        retry?.cancel()
        store.connect(PlayerProfile.serverSettings)
    }

    func phaseChanged(_ store: GameStore) {
        if store.phase == .lobby {
            attempts = 0
            return
        }
        guard case .failed = store.phase, attempts < 2, !store.isInGame else { return }
        attempts += 1
        retry?.cancel()
        retry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(self?.attempts == 1 ? 4 : 15))
            guard !Task.isCancelled, case .failed = store.phase, !store.isInGame else { return }
            store.connect(PlayerProfile.serverSettings)
        }
    }
}

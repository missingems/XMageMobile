import SwiftUI

struct ConnectionStatus {
    let title: String
    let detail: String
    let color: Color
    let isTrouble: Bool

    init(_ store: GameStore) {
        var trouble = false
        switch store.phase {
        case .idle:
            title = "Offline"
            detail = "Not connected yet."
            color = Theme.parchmentDark
            trouble = true
        case .reachingBridge, .loggingIn:
            title = "Connecting"
            detail = "Waking the engine and signing in."
            color = Theme.ember
        case .lobby, .startingGame, .playing:
            if store.isReconnecting {
                title = "Reconnecting"
                detail = "Finding your way back to the table."
                color = Theme.ember
            } else {
                title = "Connected"
                detail = "Signed in as \(store.username ?? PlayerProfile.name)."
                color = Theme.mint
            }
        case let .failed(message):
            title = "Trouble"
            detail = message
            color = Theme.rose
            trouble = true
        }
        isTrouble = trouble
    }
}

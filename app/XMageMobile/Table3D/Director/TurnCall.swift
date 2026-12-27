import Foundation

nonisolated struct TurnCall: Identifiable, Equatable, Sendable {
    let id = UUID()
    let mine: Bool
    let name: String
    let number: Int
}

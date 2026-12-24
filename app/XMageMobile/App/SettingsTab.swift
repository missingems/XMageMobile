import Foundation

nonisolated enum SettingsTab: String, CaseIterable, Sendable {
    case player = "Player"
    case stops = "Stops"
    case sound = "Sound"
    case advanced = "Advanced"
    case about = "About"
}

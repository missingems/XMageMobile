nonisolated enum SettingsTab: String, CaseIterable, Identifiable, Sendable {
    case player = "Player"
    case stops = "Stops"
    case sound = "Sound & Alerts"
    case server = "Server"
    case about = "About"

    var id: Self { self }
}

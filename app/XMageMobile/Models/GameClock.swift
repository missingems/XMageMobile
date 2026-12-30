import Foundation

nonisolated struct GameClock: Hashable, Sendable {
    let seconds: Int
    let buffer: Int
    let isRunning: Bool
    let readAt: Date

    func left(at date: Date) -> Int {
        guard isRunning else { return seconds }
        let used = max(0, date.timeIntervalSince(readAt) - Double(buffer))
        return max(0, seconds - Int(used))
    }

    static func text(_ seconds: Int) -> String {
        seconds >= 3600
            ? String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
            : String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

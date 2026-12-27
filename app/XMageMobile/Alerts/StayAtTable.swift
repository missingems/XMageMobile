import AVFoundation
import UIKit

@MainActor
final class StayAtTable {
    static let shared = StayAtTable()
    static let settingKey = "stayAtTable"
    static let limit = Duration.seconds(45 * 60)

    private var task = UIBackgroundTaskIdentifier.invalid
    private var player: AVAudioPlayer?
    private var timer: Task<Void, Never>?
    private var interruptions: Task<Void, Never>?

    func hold() {
        beginTask()
        guard UserDefaults.standard.bool(forKey: Self.settingKey), player == nil,
              let url = TableArt.url("amb-table", "m4a"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return }
        SoundBox.shared.setStaying(true)
        player.numberOfLoops = -1
        player.volume = SoundBox.shared.isMuted ? 0.01 : 0.12
        player.play()
        self.player = player
        watchInterruptions()
        timer = Task { [weak self] in
            try? await Task.sleep(for: Self.limit)
            guard !Task.isCancelled else { return }
            self?.release()
        }
    }

    func release() {
        timer?.cancel()
        timer = nil
        interruptions?.cancel()
        interruptions = nil
        if player != nil {
            player?.stop()
            player = nil
            SoundBox.shared.setStaying(false)
        }
        endTask()
    }

    private func beginTask() {
        guard task == .invalid else { return }
        task = UIApplication.shared.beginBackgroundTask(withName: "xmage.table") { [weak self] in
            self?.endTask()
        }
    }

    private func endTask() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }

    private func watchInterruptions() {
        interruptions?.cancel()
        interruptions = Task { [weak self] in
            let events = NotificationCenter.default.notifications(named: AVAudioSession.interruptionNotification)
                .map { $0.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt }
            for await raw in events {
                guard raw.flatMap(AVAudioSession.InterruptionType.init(rawValue:)) == .ended else { continue }
                SoundBox.shared.setStaying(true)
                self?.player?.play()
            }
        }
    }
}

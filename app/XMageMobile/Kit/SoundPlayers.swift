import AVFoundation

actor SoundPlayers {
    private let queue = DispatchSerialQueue(label: "table.sounds", qos: .userInitiated)
    private var players: [URL: [AVAudioPlayer]] = [:]

    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    func play(_ url: URL, volume: Float) {
        guard let player = freePlayer(url) else { return }
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    private func freePlayer(_ url: URL) -> AVAudioPlayer? {
        if let idle = players[url]?.first(where: { !$0.isPlaying }) { return idle }
        guard (players[url]?.count ?? 0) < 4, let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        players[url, default: []].append(player)
        return player
    }
}

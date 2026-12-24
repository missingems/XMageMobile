import AVFoundation

@MainActor
final class SoundBox {
    static let shared = SoundBox()

    var isMuted: Bool { UserDefaults.standard.bool(forKey: "muteSounds") }

    private var players: [String: [AVAudioPlayer]] = [:]

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
    }

    func play(_ sound: Sound, volume: Float = 1) {
        guard !isMuted else { return }
        let name = sound.variants > 1 ? "sfx-\(sound.rawValue)-\(Int.random(in: 1...sound.variants))" : "sfx-\(sound.rawValue)"
        guard let player = freePlayer(name) else { return }
        player.volume = volume
        player.currentTime = 0
        player.play()
    }

    func setStaying(_ isStaying: Bool) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(isStaying ? .playback : .ambient, options: .mixWithOthers)
        if isStaying { try? session.setActive(true) }
    }

    private func freePlayer(_ name: String) -> AVAudioPlayer? {
        if let idle = players[name]?.first(where: { !$0.isPlaying }) { return idle }
        guard (players[name]?.count ?? 0) < 4, let url = TableArt.url(name, "caf"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        players[name, default: []].append(player)
        return player
    }
}

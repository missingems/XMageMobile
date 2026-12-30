import AVFoundation

@MainActor
final class SoundBox {
    static let shared = SoundBox()

    var isMuted: Bool { UserDefaults.standard.bool(forKey: "muteSounds") }

    private let players = SoundPlayers()

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
    }

    func play(_ sound: Sound, volume: Float = 1) {
        guard !isMuted else { return }
        let name = sound.variants > 1 ? "sfx-\(sound.rawValue)-\(Int.random(in: 1...sound.variants))" : "sfx-\(sound.rawValue)"
        guard let url = TableArt.url(name, "caf") else { return }
        Task { await players.play(url, volume: volume) }
    }

    func setStaying(_ isStaying: Bool) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(isStaying ? .playback : .ambient, options: .mixWithOthers)
        if isStaying { try? session.setActive(true) }
    }
}

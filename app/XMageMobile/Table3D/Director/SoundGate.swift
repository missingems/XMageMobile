import Foundation

struct SoundGate {
    private var last: [Sound: ContinuousClock.Instant] = [:]

    mutating func play(_ sound: Sound, volume: Float = 1) {
        let now = ContinuousClock.now
        if let previous = last[sound], now - previous < .milliseconds(90) { return }
        last[sound] = now
        SoundBox.shared.play(sound, volume: volume)
    }
}

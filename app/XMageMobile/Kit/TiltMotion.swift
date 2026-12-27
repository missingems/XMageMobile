import CoreMotion
import Observation
import SwiftUI

@Observable
final class TiltMotion {
    private(set) var x: Double = 0
    private(set) var y: Double = 0

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var poll: Task<Void, Never>?
    @ObservationIgnored private var rest: (roll: Double, pitch: Double)?

    func start() {
        guard poll == nil, manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates()
        poll = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                self?.sample()
            }
        }
    }

    func stop() {
        poll?.cancel()
        poll = nil
        manager.stopDeviceMotionUpdates()
        rest = nil
        x = 0
        y = 0
    }

    private func sample() {
        guard let attitude = manager.deviceMotion?.attitude else { return }
        let base = rest ?? (attitude.roll, attitude.pitch)
        rest = (base.roll * 0.995 + attitude.roll * 0.005, base.pitch * 0.995 + attitude.pitch * 0.005)
        let nextX = max(-1, min(1, (attitude.pitch - base.pitch) * 2.5))
        let nextY = max(-1, min(1, (attitude.roll - base.roll) * 2.5))
        guard abs(nextX - x) > 0.004 || abs(nextY - y) > 0.004 else { return }
        x += (nextX - x) * 0.3
        y += (nextY - y) * 0.3
    }
}

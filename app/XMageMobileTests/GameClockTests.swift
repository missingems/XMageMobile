import Foundation
import Testing
@testable import XMage

struct GameClockTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1000)

    @Test func countsDownAfterTheBuffer() {
        let clock = GameClock(seconds: 100, buffer: 10, isRunning: true, readAt: start)
        #expect(clock.left(at: start.addingTimeInterval(5)) == 100)
        #expect(clock.left(at: start.addingTimeInterval(40)) == 70)
        #expect(clock.left(at: start.addingTimeInterval(500)) == 0)
    }

    @Test func aStoppedClockHolds() {
        let clock = GameClock(seconds: 100, buffer: 0, isRunning: false, readAt: start)
        #expect(clock.left(at: start.addingTimeInterval(60)) == 100)
    }

    @Test func showsHoursOnlyWhenNeeded() {
        #expect(GameClock.text(48) == "0:48")
        #expect(GameClock.text(749) == "12:29")
        #expect(GameClock.text(3725) == "1:02:05")
    }
}

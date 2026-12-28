import QuartzCore

final class TableTicker: NSObject {
    private let action: (CADisplayLink) -> Void

    init(action: @escaping (CADisplayLink) -> Void) {
        self.action = action
    }

    @objc func tick(_ link: CADisplayLink) {
        action(link)
    }
}

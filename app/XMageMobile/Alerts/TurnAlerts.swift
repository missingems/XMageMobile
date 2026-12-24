import Observation
import UIKit
import UserNotifications

@Observable
final class TurnAlerts {
    static let shared = TurnAlerts()
    static let remotePushEnabled = false

    private(set) var isAllowed = false
    var pendingRoute: AlertRoute?

    @ObservationIgnored private var relay: NotificationRelay?
    @ObservationIgnored private var isAttached = false

    var shouldPrime: Bool { !isAllowed && !UserDefaults.standard.bool(forKey: "alertsAsked") }

    func start() {
        guard relay == nil else { return }
        let relay = NotificationRelay { route in
            Task { @MainActor in TurnAlerts.shared.pendingRoute = route }
        }
        self.relay = relay
        UNUserNotificationCenter.current().delegate = relay
        Task { await refresh() }
    }

    func attach(to store: GameStore) {
        guard !isAttached else { return }
        isAttached = true
        let previous = store.onEvent
        store.onEvent = { [weak self, weak store] event in
            previous?(event)
            guard let store else { return }
            self?.handle(event, from: store)
        }
    }

    func dontAskAgain() {
        UserDefaults.standard.set(true, forKey: "alertsAsked")
    }

    func request() async {
        dontAskAgain()
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        await refresh()
    }

    func clear() {
        let center = UNUserNotificationCenter.current()
        center.removeAllDeliveredNotifications()
        center.removeAllPendingNotificationRequests()
    }

    private func refresh() async {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        isAllowed = status == .authorized || status == .provisional
        if isAllowed, Self.remotePushEnabled {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }

    private func handle(_ event: StoreEvent, from store: GameStore) {
        guard UIApplication.shared.applicationState != .active, store.isOnlineMatch,
              let copy = AlertCopy.make(event, game: store.game, latestLog: store.log.last?.text) else { return }
        post(copy, gameId: store.game?.gameId)
    }

    private func post(_ copy: AlertCopy, gameId: String?) {
        let content = UNMutableNotificationContent()
        content.title = copy.title
        content.body = copy.body
        content.sound = copy.group == .chat ? .default
            : UNNotificationSound(named: UNNotificationSoundName("sfx-your-turn-notify.caf"))
        content.threadIdentifier = gameId ?? "table"
        content.interruptionLevel = copy.group == .chat ? .passive : .active
        content.userInfo = AlertRoute(kind: copy.group.rawValue, gameId: gameId).userInfo
        let identifier = "\(copy.group.rawValue)-\(gameId ?? "table")"
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: nil))
    }
}

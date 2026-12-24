import UserNotifications

nonisolated final class NotificationRelay: NSObject, UNUserNotificationCenterDelegate, Sendable {
    let onOpen: @Sendable (AlertRoute) -> Void

    init(onOpen: @escaping @Sendable (AlertRoute) -> Void) {
        self.onOpen = onOpen
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        []
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let route = AlertRoute(userInfo: response.notification.request.content.userInfo) else { return }
        onOpen(route)
    }
}

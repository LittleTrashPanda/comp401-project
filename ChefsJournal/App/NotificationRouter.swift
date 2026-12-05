import Foundation
import Observation
import UserNotifications

/// Carries a tapped reminder's restaurant to the Journal tab, which opens its page.
@MainActor
@Observable
final class NotificationRouter {
    var restaurantToOpen: UUID?

    func open(restaurantID: UUID) {
        restaurantToOpen = restaurantID
    }

    func didOpenRestaurant() {
        restaurantToOpen = nil
    }
}

/// Receives taps on reminders, and shows them as banners even while the app is open.
@MainActor
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    private let router: NotificationRouter

    init(router: NotificationRouter) {
        self.router = router
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let userInfo = response.notification.request.content.userInfo
        guard let idString = userInfo[ReminderScheduler.restaurantIDKey] as? String,
              let restaurantID = UUID(uuidString: idString) else { return }
        await router.open(restaurantID: restaurantID)
    }
}

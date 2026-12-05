import Foundation
import os
import UserNotifications

/// Whether the person lets Chef's Journal send notifications.
enum ReminderAuthorization: Sendable, Equatable {
    case notDetermined
    case allowed
    case denied
}

/// A notification ready to schedule.
struct ScheduledReminder: Sendable, Equatable {
    let id: String
    let restaurantID: UUID
    let title: String
    let body: String
    let fireDate: Date
}

extension ScheduledReminder {
    /// "Been a while — You rate Hearthside Steakhouse 8.6 on average. Last visited 3 weeks ago."
    init(_ reminder: BeenAWhileReminder) {
        let average = ScoreFormatting.average(reminder.averageExperience)
        let lastVisited = String(localized: reminder.lastVisited.lastVisitedDescription(relativeTo: reminder.fireDate))
        self.init(
            id: reminder.id,
            restaurantID: reminder.restaurantID,
            title: String(localized: "Been a while"),
            body: String(localized: "You rate \(reminder.restaurantName) \(average) on average. Last visited \(lastVisited)."),
            fireDate: reminder.fireDate
        )
    }
}

@MainActor
protocol ReminderSchedulerProtocol: AnyObject {
    func authorization() async -> ReminderAuthorization
    /// Shows the system permission prompt the first time; later calls return the stored answer.
    func requestAuthorization() async throws -> Bool
    /// Replaces every pending Been-a-while reminder with `reminders`.
    func replaceReminders(with reminders: [ScheduledReminder]) async throws
    func removeAllReminders() async
    /// Delivers `reminder` after `delay` seconds, outside the Been-a-while set so a refresh doesn't cancel it.
    func sendTestReminder(_ reminder: ScheduledReminder, after delay: TimeInterval) async throws
}

/// Schedules Been-a-while reminders as local notifications. Nothing leaves the device.
@MainActor
final class ReminderScheduler: ReminderSchedulerProtocol {
    nonisolated static let identifierPrefix = "beenAWhile."
    static let testReminderID = "debug.testReminder"
    /// Read by the notification delegate, which runs off the main actor.
    nonisolated static let restaurantIDKey = "restaurantID"

    private let center: UNUserNotificationCenter
    private let calendar: Calendar

    init(center: UNUserNotificationCenter = .current(), calendar: Calendar = .current) {
        self.center = center
        self.calendar = calendar
    }

    func authorization() async -> ReminderAuthorization {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: .notDetermined
        case .authorized, .provisional, .ephemeral: .allowed
        default: .denied
        }
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func replaceReminders(with reminders: [ScheduledReminder]) async throws {
        await removeAllReminders()
        for reminder in reminders {
            try await center.add(request(for: reminder))
        }
    }

    func removeAllReminders() async {
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: pending.filter { $0.hasPrefix(Self.identifierPrefix) })
    }

    func sendTestReminder(_ reminder: ScheduledReminder, after delay: TimeInterval) async throws {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        try await center.add(UNNotificationRequest(identifier: Self.testReminderID, content: content(for: reminder),
                                                   trigger: trigger))
    }

    private func request(for reminder: ScheduledReminder) -> UNNotificationRequest {
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: reminder.id, content: content(for: reminder), trigger: trigger)
    }

    private func content(for reminder: ScheduledReminder) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default
        content.userInfo = [Self.restaurantIDKey: reminder.restaurantID.uuidString]
        return content
    }
}

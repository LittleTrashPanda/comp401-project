import Combine
import Foundation
import os

/// The Settings switch for Been-a-while reminders, reconciled with the iPhone's notification permission.
@MainActor
final class ReminderSettingsViewModel: ObservableObject {
    @Published private(set) var authorization: ReminderAuthorization = .notDetermined
    @Published private(set) var isEnabled: Bool

    private let reminders: any ReminderSchedulerProtocol
    private let defaults: UserDefaults

    init(reminders: any ReminderSchedulerProtocol = ReminderScheduler(), defaults: UserDefaults = .standard) {
        self.reminders = reminders
        self.defaults = defaults
        isEnabled = defaults.object(forKey: PreferenceKey.beenAWhileRemindersEnabled) as? Bool ?? true
    }

    /// The switch shows off when iPhone Settings blocks notifications, even if the person left it on here.
    var isSwitchOn: Bool { isEnabled && authorization != .denied }

    /// The person wants reminders but has turned notifications off for the app in iPhone Settings.
    var needsSystemPermission: Bool { isEnabled && authorization == .denied }

    func loadAuthorization() async {
        authorization = await reminders.authorization()
    }

    func setEnabled(_ enabled: Bool) async {
        isEnabled = enabled
        defaults.set(enabled, forKey: PreferenceKey.beenAWhileRemindersEnabled)
        guard enabled else {
            await reminders.removeAllReminders()
            return
        }
        if authorization == .notDetermined {
            defaults.set(true, forKey: PreferenceKey.hasOfferedReminders)
            do {
                _ = try await reminders.requestAuthorization()
            } catch {
                Logger.reminders.error("Asking for notification permission failed: \(error.localizedDescription, privacy: .public)")
            }
        }
        await loadAuthorization()
    }

    #if DEBUG
    static let testReminderDelay: TimeInterval = 10

    /// Shown under the test button: when to expect the reminder, or what's stopping it.
    @Published private(set) var testReminderStatus: String?

    /// Sends a real reminder for the most recently visited restaurant in a few seconds,
    /// so the notification and tapping it can be checked without waiting for 5 PM.
    func sendTestReminder(from store: any JournalStoreProtocol, now: Date = .now) async {
        if authorization == .notDetermined {
            await setEnabled(true)
        }
        guard authorization == .allowed else {
            testReminderStatus = String(localized: "Allow notifications for Chef's Journal first.")
            return
        }
        do {
            guard let restaurant = try store.restaurants(matching: "").first else {
                testReminderStatus = String(localized: "Log a visit first, so the reminder has a restaurant to open.")
                return
            }
            let summary = RestaurantStatsCalculator.summary(for: (restaurant.visits ?? []).map(VisitSnapshot.init))
            let reminder = BeenAWhileReminder(
                id: ReminderScheduler.testReminderID, restaurantID: restaurant.id, restaurantName: restaurant.name,
                averageExperience: summary.averageExperience ?? 0, lastVisited: summary.lastVisited ?? now, fireDate: now
            )
            try await reminders.sendTestReminder(ScheduledReminder(reminder), after: Self.testReminderDelay)
            testReminderStatus = String(localized: "A reminder for \(restaurant.name) will arrive in 10 seconds.")
        } catch {
            Logger.reminders.error("Sending a test reminder failed: \(error.localizedDescription, privacy: .public)")
            testReminderStatus = error.localizedDescription
        }
    }
    #endif
}

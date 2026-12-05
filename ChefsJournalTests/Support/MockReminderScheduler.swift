import Foundation
@testable import ChefsJournal

/// Records reminder calls instead of touching the real notification center.
@MainActor
final class MockReminderScheduler: ReminderSchedulerProtocol {
    var authorizationToReturn = ReminderAuthorization.allowed
    var grantsPermission = true
    private(set) var permissionRequests = 0
    private(set) var scheduled: [ScheduledReminder] = []
    private(set) var removeAllCount = 0
    private(set) var testReminders: [ScheduledReminder] = []

    func authorization() async -> ReminderAuthorization {
        authorizationToReturn
    }

    func requestAuthorization() async throws -> Bool {
        permissionRequests += 1
        authorizationToReturn = grantsPermission ? .allowed : .denied
        return grantsPermission
    }

    func replaceReminders(with reminders: [ScheduledReminder]) async throws {
        scheduled = reminders
    }

    func removeAllReminders() async {
        removeAllCount += 1
        scheduled = []
    }

    func sendTestReminder(_ reminder: ScheduledReminder, after delay: TimeInterval) async throws {
        testReminders.append(reminder)
    }
}

extension UserDefaults {
    /// A throwaway defaults store so tests never read or write the app's real preferences.
    static func isolated() -> UserDefaults {
        let name = "ChefsJournalTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}

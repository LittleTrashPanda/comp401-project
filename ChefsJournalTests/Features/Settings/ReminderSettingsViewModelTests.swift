import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct ReminderSettingsViewModelTests {
    private let reminders = MockReminderScheduler()
    private let defaults = UserDefaults.isolated()

    private func makeViewModel() -> ReminderSettingsViewModel {
        ReminderSettingsViewModel(reminders: reminders, defaults: defaults)
    }

    @Test func remindersAreOnByDefault() async {
        let viewModel = makeViewModel()
        await viewModel.loadAuthorization()
        #expect(viewModel.isSwitchOn)
    }

    @Test func switchingOffClearsPendingReminders() async {
        let viewModel = makeViewModel()
        await viewModel.setEnabled(false)

        #expect(!viewModel.isSwitchOn)
        #expect(reminders.removeAllCount == 1)
        #expect(defaults.object(forKey: PreferenceKey.beenAWhileRemindersEnabled) as? Bool == false)
    }

    @Test func switchingOnBeforeBeingAskedRequestsPermission() async {
        reminders.authorizationToReturn = .notDetermined
        defaults.set(false, forKey: PreferenceKey.beenAWhileRemindersEnabled)
        let viewModel = makeViewModel()
        await viewModel.loadAuthorization()

        await viewModel.setEnabled(true)

        #expect(reminders.permissionRequests == 1)
        #expect(viewModel.isSwitchOn)
    }

    @Test func blockedInIPhoneSettingsShowsSwitchOffAndOffersSettings() async {
        reminders.authorizationToReturn = .denied
        let viewModel = makeViewModel()
        await viewModel.loadAuthorization()

        #expect(!viewModel.isSwitchOn)
        #expect(viewModel.needsSystemPermission)
    }

    @Test func testReminderUsesMostRecentRestaurant() async throws {
        let journal = try TestJournal()
        try journal.store.saveNewVisit(Fixtures.visit(at: "Hearthside Steakhouse", experience: 9))
        let viewModel = makeViewModel()
        await viewModel.loadAuthorization()

        await viewModel.sendTestReminder(from: journal.store)

        #expect(reminders.testReminders.map(\.title) == ["Been a while"])
        #expect(reminders.testReminders.first?.body.contains("Hearthside Steakhouse") == true)
        #expect(viewModel.testReminderStatus == "A reminder for Hearthside Steakhouse will arrive in 10 seconds.")
    }

    @Test func testReminderNeedsAVisitFirst() async throws {
        // Held in a constant: the store's database is released along with the journal.
        let emptyJournal = try TestJournal()
        let viewModel = makeViewModel()
        await viewModel.loadAuthorization()

        await viewModel.sendTestReminder(from: emptyJournal.store)

        #expect(reminders.testReminders.isEmpty)
        #expect(viewModel.testReminderStatus == "Log a visit first, so the reminder has a restaurant to open.")
    }
}

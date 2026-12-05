import Foundation
import SwiftData
import Testing
@testable import ChefsJournal

@MainActor
struct JournalViewModelTests {
    private let reminders = MockReminderScheduler()
    private let defaults = UserDefaults.isolated()

    private func makeViewModel() -> JournalViewModel {
        JournalViewModel(reminders: reminders, defaults: defaults)
    }

    @Test func visitSavedShowsToast() async {
        let viewModel = makeViewModel()
        await viewModel.visitSaved()
        #expect(viewModel.toastMessage == "Visit saved to your journal")
    }

    @Test func firstSavedVisitAsksForNotificationPermissionOnce() async {
        let viewModel = makeViewModel()
        await viewModel.visitSaved()
        await viewModel.visitSaved()
        #expect(reminders.permissionRequests == 1)
    }

    @Test func noPermissionPromptWhenRemindersAreSwitchedOff() async {
        defaults.set(false, forKey: PreferenceKey.beenAWhileRemindersEnabled)
        await makeViewModel().visitSaved()
        #expect(reminders.permissionRequests == 0)
    }

    @Test func seededJournalSchedulesHearthsideReminder() async throws {
        let now = Date.now
        let visits = try PreviewData.visitSnapshots(now: now)

        await makeViewModel().refreshReminders(visits: visits, now: now)

        #expect(reminders.scheduled.contains { $0.body.contains("Hearthside Steakhouse") })
        #expect(reminders.scheduled.allSatisfy { $0.title == "Been a while" })
    }

    @Test func overdueReminderIsOnlyScheduledOnceAcrossRefreshes() async throws {
        let now = Date.now
        let visits = try PreviewData.visitSnapshots(now: now)
        let viewModel = makeViewModel()

        await viewModel.refreshReminders(visits: visits, now: now)
        let first = reminders.scheduled.filter { $0.fireDate <= now.addingTimeInterval(86_400) }
        await viewModel.refreshReminders(visits: visits, now: now.addingTimeInterval(86_400 * 2))

        #expect(!first.isEmpty)
        #expect(!reminders.scheduled.contains { scheduled in first.contains { $0.id == scheduled.id } })
    }

    @Test func nothingIsScheduledWithoutPermission() async throws {
        reminders.authorizationToReturn = .denied
        await makeViewModel().refreshReminders(visits: try PreviewData.visitSnapshots(now: .now))
        #expect(reminders.scheduled.isEmpty)
    }

    @Test func reminderTextNamesTheRestaurantAndAverage() {
        let lastVisited = Date(timeIntervalSince1970: 1_800_000_000)
        let reminder = BeenAWhileReminder(id: "x", restaurantID: UUID(), restaurantName: "Hearthside Steakhouse",
                                          averageExperience: 8.6, lastVisited: lastVisited,
                                          fireDate: lastVisited.addingTimeInterval(86_400 * 21))

        let scheduled = ScheduledReminder(reminder)

        #expect(scheduled.body == "You rate Hearthside Steakhouse 8.6 on average. Last visited 3 weeks ago.")
    }

    @Test func launchSketchPlaysOncePerLaunch() {
        let viewModel = makeViewModel()
        #expect(!viewModel.hasPlayedLaunchSketch)
        viewModel.launchSketchStarted()
        #expect(viewModel.hasPlayedLaunchSketch)
    }
}

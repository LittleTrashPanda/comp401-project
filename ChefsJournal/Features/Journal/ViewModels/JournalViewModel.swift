import Combine
import Foundation
import os

@MainActor
final class JournalViewModel: ObservableObject {
    @Published var isPresentingNewVisit = false
    @Published var toastMessage: String?
    /// The burger sketch plays once per launch. The view model lives as long as the Journal tab,
    /// so coming back to the screen shows the finished drawing instead of replaying it.
    private(set) var hasPlayedLaunchSketch = false

    private let formatter: JournalRowFormatter
    private let reminders: any ReminderSchedulerProtocol
    private let defaults: UserDefaults

    init(formatter: JournalRowFormatter = JournalRowFormatter(),
         reminders: any ReminderSchedulerProtocol = ReminderScheduler(),
         defaults: UserDefaults = .standard) {
        self.formatter = formatter
        self.reminders = reminders
        self.defaults = defaults
    }

    func rows(for visits: [Visit], now: Date) -> [JournalRowDisplay] {
        visits.map { visit in
            JournalRowDisplay(
                row: formatter.row(for: VisitSnapshot(visit), now: now),
                photoData: visit.orderedDishes.lazy.compactMap(\.photoData).first
            )
        }
    }

    func launchSketchStarted() {
        hasPlayedLaunchSketch = true
    }

    func startNewLog() {
        isPresentingNewVisit = true
    }

    /// Confirms the save and, after the very first one, offers Been-a-while reminders.
    func visitSaved() async {
        toastMessage = String(localized: "Visit saved to your journal")
        await offerRemindersIfNeeded()
    }

    // MARK: Been-a-while reminders

    private var remindersEnabled: Bool {
        defaults.object(forKey: PreferenceKey.beenAWhileRemindersEnabled) as? Bool ?? true
    }

    private var remindedIDs: Set<String> {
        get { Set(defaults.stringArray(forKey: PreferenceKey.remindedBeenAWhileIDs) ?? []) }
        set { defaults.set(Array(newValue).sorted(), forKey: PreferenceKey.remindedBeenAWhileIDs) }
    }

    /// Asks for notification permission once, right after the first saved visit, when the reminder makes sense.
    private func offerRemindersIfNeeded() async {
        guard !defaults.bool(forKey: PreferenceKey.hasOfferedReminders), remindersEnabled else { return }
        defaults.set(true, forKey: PreferenceKey.hasOfferedReminders)
        do {
            _ = try await reminders.requestAuthorization()
        } catch {
            Logger.reminders.error("Asking for notification permission failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Reschedules reminders from the current journal. Called whenever visits change or the app returns to the foreground.
    func refreshReminders(visits: [VisitSnapshot], now: Date = .now) async {
        guard remindersEnabled, await reminders.authorization() == .allowed else { return }
        let plan = BeenAWhileFinder.plan(restaurants: RestaurantSnapshot.grouping(visits), now: now,
                                         alreadyReminded: remindedIDs)
        do {
            try await reminders.replaceReminders(with: plan.reminders.map(ScheduledReminder.init))
            // Forget stretches that ended (a new visit, or the average dropped) so the set stays small.
            remindedIDs = remindedIDs.intersection(plan.currentIDs).union(plan.reminders.map(\.id))
        } catch {
            Logger.reminders.error("Scheduling reminders failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

struct JournalRowDisplay: Identifiable {
    let row: JournalRow
    let photoData: Data?

    var id: UUID { row.id }
}

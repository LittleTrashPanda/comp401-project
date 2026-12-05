import Foundation

/// UserDefaults keys for simple preferences.
enum PreferenceKey {
    static let iCloudSyncEnabled = "iCloudSyncEnabled"
    static let insightsOptIn = "insightsOptIn"
    /// The Settings switch for Been-a-while reminders. On unless the person turns it off.
    static let beenAWhileRemindersEnabled = "beenAWhileRemindersEnabled"
    /// Set once the notification permission prompt has been shown after the first saved visit.
    static let hasOfferedReminders = "hasOfferedReminders"
    /// Reminder IDs already scheduled, so a stretch away is only reminded about once.
    static let remindedBeenAWhileIDs = "remindedBeenAWhileIDs"
}

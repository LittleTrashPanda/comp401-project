import SwiftUI
import UIKit

struct SettingsView: View {
    let store: any JournalStoreProtocol

    @AppStorage(PreferenceKey.iCloudSyncEnabled) private var isSyncEnabled = false
    @AppStorage(PreferenceKey.insightsOptIn) private var isInsightsOptedIn = false
    @StateObject private var reminderSettings = ReminderSettingsViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Group {
                    Section {
                        PrivacyCardView()
                    }
                    Section("Journal") {
                        NavigationLink(value: SettingsRoute.diners) {
                            Label("Diners", systemImage: "person.2")
                        }
                    }
                    ReminderSettingsSection(viewModel: reminderSettings)
                    #if DEBUG
                    TestReminderSection(viewModel: reminderSettings, store: store)
                    #endif
                    Section("Your data") {
                        SettingsRow(route: .backup, title: "Backup & Sync", systemImage: "icloud",
                                    detail: CloudSyncConfiguration.isAvailable && isSyncEnabled ? "On" : "Off")
                        SettingsRow(route: .export, title: "Export", systemImage: "square.and.arrow.down", detail: "CSV or PDF")
                        SettingsRow(route: .privacy, title: "Privacy & Insights", systemImage: "lock",
                                    detail: isInsightsOptedIn ? "Contribution on" : "Contribution off")
                    }
                }
                .journalListRow()
            }
            .scrollContentBackground(.hidden)
            .background(.journalPaper)
            .navigationTitle("Settings")
            .navigationDestination(for: SettingsRoute.self) { route in
                Group {
                    switch route {
                    case .diners: DinersView(store: store)
                    case .backup: BackupView()
                    case .export: ExportView()
                    case .privacy: PrivacyInsightsView()
                    }
                }
                .journalBackButton()
            }
        }
        // Re-checked on return, in case notifications were turned on or off in iPhone Settings.
        .task(id: scenePhase == .active) { await reminderSettings.loadAuthorization() }
    }
}

#if DEBUG
/// Sends a real reminder in a few seconds. Only in builds run from Xcode, never in the App Store version.
private struct TestReminderSection: View {
    @ObservedObject var viewModel: ReminderSettingsViewModel
    let store: any JournalStoreProtocol

    var body: some View {
        Section {
            Button("Send a test reminder", systemImage: "bell.badge") {
                Task { await viewModel.sendTestReminder(from: store) }
            }
            .accessibilityIdentifier("sendTestReminderButton")
            if let status = viewModel.testReminderStatus {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(.journalMuted)
            }
        } header: {
            Text("Testing")
        } footer: {
            Text("Only shown in builds run from Xcode. Tap the reminder when it arrives to check it opens the restaurant.")
        }
    }
}
#endif

/// The Been-a-while reminders switch, with a way into iPhone Settings if notifications are blocked there.
private struct ReminderSettingsSection: View {
    @ObservedObject var viewModel: ReminderSettingsViewModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { viewModel.isSwitchOn },
                                 set: { isOn in Task { await viewModel.setEnabled(isOn) } })) {
                Label("Been-a-while reminders", systemImage: "bell")
            }
            .tint(.journalUmber)
            .accessibilityIdentifier("beenAWhileRemindersToggle")
            if viewModel.needsSystemPermission {
                Button("Allow notifications in iPhone Settings", systemImage: "gear") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text(viewModel.needsSystemPermission
                 ? "Notifications are turned off for Chef's Journal in iPhone Settings."
                 : "A reminder at 5 PM when a restaurant you rate 8 or higher hasn't seen you in 3 weeks.")
        }
    }
}

private struct SettingsRow: View {
    let route: SettingsRoute
    let title: LocalizedStringKey
    let systemImage: String
    let detail: LocalizedStringKey

    var body: some View {
        NavigationLink(value: route) {
            LabeledContent {
                Text(detail)
            } label: {
                Label(title, systemImage: systemImage)
            }
        }
    }
}

/// Lock icon and the private-by-design promise.
struct PrivacyCardView: View {
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            Image(systemName: "lock")
                .font(.title2)
                .foregroundStyle(.journalUmber)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                PrivacyLineView()
                    .font(.headline)
                    .foregroundStyle(.journalInk)
                Text("Chef's Journal keeps your blunt notes to yourself. No account, no profile, no public scores.")
                    .fixedSize(horizontal: false, vertical: true)
                    .font(.footnote)
                    .foregroundStyle(.journalMuted)
            }
        }
        .padding(.vertical, Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Settings") {
    let container = PreviewData.makeContainer()
    SettingsView(store: JournalStore(modelContext: container.mainContext))
        .modelContainer(container)
}

#Preview("Dark, accessibility size") {
    let container = PreviewData.makeContainer()
    SettingsView(store: JournalStore(modelContext: container.mainContext))
        .modelContainer(container)
        .preferredColorScheme(.dark)
        .environment(\.dynamicTypeSize, .accessibility3)
}

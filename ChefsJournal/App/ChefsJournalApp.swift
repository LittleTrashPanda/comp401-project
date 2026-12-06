import os
import SwiftData
import SwiftUI
import UserNotifications

@main
struct ChefsJournalApp: App {
    @State private var modelContainer: ModelContainer
    @State private var journalStore: JournalStore
    @State private var didFailToOpenStore: Bool
    @State private var notificationRouter: NotificationRouter
    /// Kept here because the notification center holds its delegate weakly.
    @State private var notificationDelegate: NotificationDelegate
    @AppStorage(PreferenceKey.iCloudSyncEnabled) private var isSyncEnabled = false

    init() {
        let launch = AppLaunch.openJournal(cloudKit: CloudSyncConfiguration.isActive())
        _modelContainer = State(initialValue: launch.container)
        _journalStore = State(initialValue: JournalStore(modelContext: launch.container.mainContext))
        _didFailToOpenStore = State(initialValue: launch.didFailToOpenStore)
        SystemControlAppearance.apply()
        // Set before launch finishes so a tap that opened the app is not missed.
        let router = NotificationRouter()
        let delegate = NotificationDelegate(router: router)
        UNUserNotificationCenter.current().delegate = delegate
        _notificationRouter = State(initialValue: router)
        _notificationDelegate = State(initialValue: delegate)
    }

    var body: some Scene {
        WindowGroup {
            RootTabView(store: journalStore)
                .id(ObjectIdentifier(modelContainer))
                .environment(notificationRouter)
                .onChange(of: isSyncEnabled) { rebuildContainer() }
                .alert("Your journal couldn’t be opened", isPresented: $didFailToOpenStore) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text("Anything you log now won’t be kept after you close the app. Restart Chef's Journal to try again.")
                }
        }
        .modelContainer(modelContainer)
    }

    /// Reopens the store with or without CloudKit when the sync preference changes.
    private func rebuildContainer() {
        guard CloudSyncConfiguration.isAvailable else { return }
        let launch = AppLaunch.openJournal(cloudKit: CloudSyncConfiguration.isActive())
        modelContainer = launch.container
        journalStore = JournalStore(modelContext: launch.container.mainContext)
        didFailToOpenStore = launch.didFailToOpenStore
    }
}

/// Builds the app's container, honouring the DEBUG launch arguments used by UI tests and manual checks.
@MainActor
enum AppLaunch {
    static let uiTestingArgument = "-uiTesting"
    static let seedSampleDataArgument = "-seedSampleData"
    static let seedLargeJournalArgument = "-seedLargeJournal"
    private static let largeJournalVisitCount = 500

    struct Result {
        let container: ModelContainer
        /// True when the on-disk store failed and a temporary in-memory one is in use.
        let didFailToOpenStore: Bool
    }

    static func openJournal(
        cloudKit: Bool,
        arguments: [String] = ProcessInfo.processInfo.arguments,
        makeContainer: (_ inMemory: Bool, _ cloudKit: Bool) throws -> ModelContainer = ModelContainerFactory.make
    ) -> Result {
        let inMemory = arguments.contains(uiTestingArgument)
        do {
            let container = try makeContainer(inMemory, cloudKit && !inMemory)
            fillMissingQuantityScores(in: container)
            seedIfRequested(container, arguments: arguments)
            return Result(container: container, didFailToOpenStore: false)
        } catch {
            Logger.persistence.fault("Opening the journal failed: \(error.localizedDescription, privacy: .public)")
            return Result(container: makeFallbackContainer(), didFailToOpenStore: true)
        }
    }

    /// A failure here only leaves older dishes without a quantity score, so the journal still opens.
    private static func fillMissingQuantityScores(in container: ModelContainer) {
        do {
            let filledCount = try ScoreSplitMigration.fillMissingQuantityScores(in: container.mainContext)
            if filledCount > 0 {
                Logger.persistence.info("Filled in quantity scores for \(filledCount, privacy: .public) older dishes")
            }
        } catch {
            Logger.persistence.error("Filling in quantity scores failed: \(error.localizedDescription, privacy: .public)")
        }
    }

        private static func makeFallbackContainer() -> ModelContainer {
        do {
            return try ModelContainerFactory.make(inMemory: true)
        } catch {
            fatalError("Could not create even an in-memory journal: \(error)")
        }
    }

    private static func seedIfRequested(_ container: ModelContainer, arguments: [String]) {
        #if DEBUG
        do {
            if arguments.contains(seedSampleDataArgument) {
                try PreviewData.seed(into: container.mainContext, now: .now)
            }
            if arguments.contains(seedLargeJournalArgument) {
                try PreviewData.seedLargeJournal(into: container.mainContext, visitCount: largeJournalVisitCount, now: .now)
            }
        } catch {
            Logger.persistence.error("Seeding sample data failed: \(error.localizedDescription, privacy: .public)")
        }
        #endif
    }
}

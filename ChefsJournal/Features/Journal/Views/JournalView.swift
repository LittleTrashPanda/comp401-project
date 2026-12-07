import SwiftData
import SwiftUI

struct JournalView: View {
    let store: any JournalStoreProtocol

    @StateObject private var viewModel = JournalViewModel()
    @Query(sort: \Visit.date, order: .reverse) private var visits: [Visit]
    @Environment(NotificationRouter.self) private var notificationRouter
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(PreferenceKey.beenAWhileRemindersEnabled) private var remindersEnabled = true
    @State private var path = NavigationPath()

    var body: some View {
        let snapshots = visits.map(VisitSnapshot.init)
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Spacing.section) {
                    JournalHeroView(onNewLog: viewModel.startNewLog, playsSketch: !viewModel.hasPlayedLaunchSketch,
                                    onSketchStarted: viewModel.launchSketchStarted)
                    recentVisits
                }
                .padding(.horizontal, Spacing.gutter)
                .padding(.bottom, Spacing.section)
            }
            .background(.journalPaper)
            .toolbar(.hidden, for: .navigationBar)
            .journalDestinations(store: store)
            .successToast(message: $viewModel.toastMessage)
            .sheet(isPresented: $viewModel.isPresentingNewVisit) {
                NewVisitSheet(store: store) { Task { await viewModel.visitSaved() } }
            }
        }
        // Coming back to the app may follow a change to notification permission in iPhone Settings.
        .task(id: ReminderRefreshKey(visits: snapshots, isEnabled: remindersEnabled, isActive: scenePhase == .active)) {
            await viewModel.refreshReminders(visits: snapshots)
        }
        .onChange(of: notificationRouter.restaurantToOpen, initial: true) { _, restaurantID in
            guard let restaurantID else { return }
            path.append(RestaurantRoute(id: restaurantID))
            notificationRouter.didOpenRestaurant()
        }
    }

    @ViewBuilder
    private var recentVisits: some View {
        if visits.isEmpty {
            EmptyStateView(systemImage: "book.closed", title: "No visits yet",
                           message: "Log your first meal and it will appear here.") {
                Button("New Log", systemImage: "plus", action: viewModel.startNewLog)
                    .buttonStyle(PrimaryButtonStyle())
            }
        } else {
            JournalRecentVisitsSection(rows: viewModel.rows(for: visits, now: .now))
        }
    }
}

private struct ReminderRefreshKey: Hashable {
    let visits: [VisitSnapshot]
    let isEnabled: Bool
    let isActive: Bool
}

private struct JournalRecentVisitsSection: View {
    let rows: [JournalRowDisplay]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Recent visits")
                    .font(.headline)
                Spacer()
                Text("Dish average")
                    .font(.caption)
                    .foregroundStyle(.journalMuted)
            }
            .padding(.bottom, Spacing.xs)
            ForEach(rows) { display in
                NavigationLink(value: RestaurantRoute(id: display.row.restaurantID, visitID: display.row.id)) {
                    JournalVisitRow(row: display.row, photoData: display.photoData)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("journalVisitRow")
                Divider().overlay(.journalRule)
            }
        }
    }
}

#Preview("Populated") {
    let container = PreviewData.makeContainer()
    JournalView(store: JournalStore(modelContext: container.mainContext))
        .modelContainer(container)
        .environment(NotificationRouter())
}

#Preview("Empty") {
    let container = PreviewData.makeContainer(seeded: false)
    JournalView(store: JournalStore(modelContext: container.mainContext))
        .modelContainer(container)
        .environment(NotificationRouter())
}

#Preview("Dark, accessibility size") {
    let container = PreviewData.makeContainer()
    JournalView(store: JournalStore(modelContext: container.mainContext))
        .modelContainer(container)
        .environment(NotificationRouter())
        .preferredColorScheme(.dark)
        .environment(\.dynamicTypeSize, .accessibility3)
}

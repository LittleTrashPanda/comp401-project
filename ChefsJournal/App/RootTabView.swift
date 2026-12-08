import os
import SwiftUI

struct RootTabView: View {
    enum TabID: Hashable {
        case journal
        case search
        case settings
    }

    let store: any JournalStoreProtocol

    @Environment(NotificationRouter.self) private var notificationRouter
    @State private var selectedTab = TabID.journal

    private static let tabItems: [JournalTabBar<TabID>.Item] = [
        .init(value: .journal, title: "Journal", systemImage: "book.closed", accessibilityIdentifier: "journalTab"),
        .init(value: .search, title: "Search", systemImage: "magnifyingglass", accessibilityIdentifier: "searchTab"),
        .init(value: .settings, title: "Settings", systemImage: "gearshape", accessibilityIdentifier: "settingsTab"),
    ]

    var body: some View {
        // The system tab bar is glass, so it's hidden and the journal's opaque one sits beneath the TabView.
        // Below rather than overlaid, so no screen, pushed or not, can scroll under it. TabView still keeps
        // each tab's navigation and scroll position, and takes hidden tabs out of VoiceOver.
        VStack(spacing: 0) {
            TabView(selection: $selectedTab) {
                Tab(value: TabID.journal) {
                    JournalView(store: store).toolbarVisibility(.hidden, for: .tabBar)
                }
                Tab(value: TabID.search) {
                    HistoryView(store: store).toolbarVisibility(.hidden, for: .tabBar)
                }
                Tab(value: TabID.settings) {
                    SettingsView(store: store).toolbarVisibility(.hidden, for: .tabBar)
                }
            }
            JournalTabBar(items: Self.tabItems, selection: $selectedTab)
        }
        // The keyboard covers the tab bar, as it does the system one, rather than pushing it up.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .tint(.journalUmber)
        .toggleStyle(JournalToggleStyle())
        .task { seedOwner() }
        // A tapped reminder opens its restaurant from the Journal tab.
        .onChange(of: notificationRouter.restaurantToOpen, initial: true) { _, restaurantID in
            if restaurantID != nil { selectedTab = .journal }
        }
    }

    private func seedOwner() {
        do {
            try store.seedOwnerIfNeeded()
        } catch {
            Logger.persistence.error("Creating the owner diner failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

#Preview("Light") {
    let container = PreviewData.makeContainer()
    RootTabView(store: JournalStore(modelContext: container.mainContext))
        .modelContainer(container)
        .environment(NotificationRouter())
}

#Preview("Dark") {
    let container = PreviewData.makeContainer()
    RootTabView(store: JournalStore(modelContext: container.mainContext))
        .modelContainer(container)
        .environment(NotificationRouter())
        .preferredColorScheme(.dark)
}

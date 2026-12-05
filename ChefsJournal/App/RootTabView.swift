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

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Journal", systemImage: "book.closed", value: TabID.journal) {
                JournalView(store: store)
            }
            Tab("Search", systemImage: "magnifyingglass", value: TabID.search) {
                HistoryView(store: store)
            }
            Tab("Settings", systemImage: "gearshape", value: TabID.settings) {
                SettingsView(store: store)
            }
        }
        .tint(.journalCobalt)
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

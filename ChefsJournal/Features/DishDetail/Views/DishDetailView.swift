import SwiftData
import SwiftUI

/// A dish at every location of one restaurant: title, photo gallery, averages, every entry and a comparison.
/// Tapping an entry, or a Compare row, opens that entry's sheet.
struct DishDetailView: View {
    let route: DishRoute
    private let store: any JournalStoreProtocol

    @StateObject private var viewModel: DishDetailViewModel
    @Query(sort: \Visit.date, order: .reverse) private var visits: [Visit]
    @Environment(\.dismiss) private var dismiss

    init(store: any JournalStoreProtocol, route: DishRoute) {
        self.route = route
        self.store = store
        _viewModel = StateObject(wrappedValue: DishDetailViewModel(store: store))
    }

    var body: some View {
        Group {
            if let display = viewModel.display(for: visits, route: route) {
                content(display)
            } else {
                EmptyStateView(systemImage: "fork.knife", title: "Dish not found",
                               message: "This dish is no longer in your journal.")
            }
        }
        .background(.journalPaper)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $viewModel.selectedEntry, onDismiss: viewModel.entrySheetDidClose) { selection in
            DishEntrySheet(route: route, selection: selection, viewModel: viewModel)
        }
        .navigationDestination(item: $viewModel.otherRestaurantRoute) { otherRoute in
            DishDetailView(store: store, route: otherRoute)
                .journalBackButton()
        }
        .alert("Something went wrong", isPresented: pageErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .task { viewModel.loadDiners() }
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in if shouldDismiss { dismiss() } }
    }

    private func content(_ display: DishDetailDisplay) -> some View {
        let photoEntries = display.photoEntries
        return ScrollView {
            VStack(alignment: .leading, spacing: Spacing.section) {
                DishTitleHeader(display: display)
                if !photoEntries.isEmpty {
                    DishPhotoGallery(entries: photoEntries) { id in viewModel.entry(withID: id, in: visits)?.photoData }
                }
                SummaryStripView(columns: [
                    .init(value: display.averageTasteText, caption: "Avg. taste"),
                    .init(value: display.averagePriceText, caption: "Avg. price"),
                    .init(value: display.averageQuantityText, caption: "Avg. quantity"),
                    .init(value: display.lastOrderedText, caption: "Last ordered"),
                ])
                DishEntriesSection(entries: display.entries, onSelect: viewModel.select)
                if display.comparison.count > 1 {
                    DishCompareSection(rows: display.comparison, onSelect: viewModel.select)
                }
            }
            .padding(.horizontal, Spacing.gutter)
            .padding(.bottom, Spacing.section)
        }
    }

    /// Errors raised while an entry's sheet is open are shown on that sheet instead.
    private var pageErrorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil && viewModel.selectedEntry == nil },
                set: { if !$0, viewModel.errorMessage != nil { viewModel.errorMessage = nil } })
    }
}

#Preview("Several entries") {
    let container = PreviewData.makeContainer()
    NavigationStack {
        DishDetailView(store: JournalStore(modelContext: container.mainContext),
                       route: DishRoute(restaurantName: "Bella Italia", dishName: "Spaghetti Carbonara"))
    }
    .modelContainer(container)
}

#Preview("One entry, accessibility size") {
    let container = PreviewData.makeContainer()
    NavigationStack {
        DishDetailView(store: JournalStore(modelContext: container.mainContext),
                       route: DishRoute(restaurantName: "Sakura Sushi", dishName: "California Roll"))
    }
    .modelContainer(container)
    .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Not found") {
    let container = PreviewData.makeContainer(seeded: false)
    NavigationStack {
        DishDetailView(store: JournalStore(modelContext: container.mainContext),
                       route: DishRoute(restaurantName: "Nowhere", dishName: "Nothing"))
    }
    .modelContainer(container)
}

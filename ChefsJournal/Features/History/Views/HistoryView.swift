import SwiftData
import SwiftUI

struct HistoryView: View {
    let store: any JournalStoreProtocol

    @StateObject private var viewModel = HistoryViewModel()
    @Query(sort: \Visit.date) private var visits: [Visit]

    var body: some View {
        let snapshots = visits.map(VisitSnapshot.init)
        NavigationStack {
            HistoryContent(viewModel: viewModel)
                .background(.journalPaper)
                .navigationTitle("Search")
                // Always shown, rather than hidden until the list is pulled down.
                .searchable(text: $viewModel.filter.searchText, placement: .navigationBarDrawer(displayMode: .always),
                            prompt: "Restaurant or dish")
                .sheet(isPresented: $viewModel.isShowingFilters) {
                    HistoryFiltersSheet(viewModel: viewModel)
                }
                .journalDestinations(store: store)
                .task(id: HistoryRefreshKey(visits: snapshots, filter: viewModel.filter)) {
                    await viewModel.refresh(visits: snapshots)
                }
        }
    }
}

private struct HistoryRefreshKey: Hashable {
    let visits: [VisitSnapshot]
    let filter: HistoryFilter
}

/// The Filters button and Restaurants/Dishes segment above the results.
private struct HistoryContent: View {
    @ObservedObject var viewModel: HistoryViewModel

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                FiltersButton(viewModel: viewModel)
                Picker("Show", selection: $viewModel.filter.segment) {
                    Text("Restaurants").tag(HistoryFilter.Segment.restaurants)
                    Text("Dishes").tag(HistoryFilter.Segment.dishes)
                }
                .pickerStyle(.segmented)
            }
            .padding(.horizontal, Spacing.gutter)
            .padding(.bottom, Spacing.xs)
            List {
                HistoryResultsSection(viewModel: viewModel)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }
}

/// An eyebrow-styled button; the icon fills while any filter is set, so active filters stay visible.
private struct FiltersButton: View {
    @ObservedObject var viewModel: HistoryViewModel

    var body: some View {
        Button(action: viewModel.showFilters) {
            Label {
                Text("Filters")
                    .textCase(.uppercase)
                    .tracking(Typography.eyebrowTracking)
            } icon: {
                Image(systemName: viewModel.hasActiveFilters
                      ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
            }
            .font(.journalEyebrow)
            .foregroundStyle(.journalCobalt)
            .frame(minHeight: Sizing.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Filters"))
        .accessibilityValue(Text(viewModel.hasActiveFilters ? "On" : "Off"))
    }
}

private struct HistoryResultsSection: View {
    @ObservedObject var viewModel: HistoryViewModel

    var body: some View {
        if viewModel.results.isEmpty {
            EmptyStateView(systemImage: "magnifyingglass", title: "No matches",
                           message: "Try a different search or fewer filters.")
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        } else {
            Section {
                ForEach(viewModel.results) { result in
                    NavigationLink(value: route(for: result)) {
                        HistoryRow(result: result, viewModel: viewModel)
                    }
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("historyRow")
                }
            } header: {
                HStack {
                    Text("\(viewModel.results.count) results")
                    Spacer()
                    Text(viewModel.sortLabel)
                        .foregroundStyle(.journalMuted)
                }
                .font(.footnote.weight(.semibold))
            }
        }
    }

    private func route(for result: HistoryResult) -> HistoryRoute {
        switch result.kind {
        case .restaurant: .restaurant(RestaurantRoute(id: result.restaurantID))
        case .dish: .dish(DishRoute(restaurantName: result.restaurantName, dishName: result.name))
        }
    }
}

/// Wraps both destinations so a single NavigationLink type serves restaurants and dishes.
enum HistoryRoute: Hashable {
    case restaurant(RestaurantRoute)
    case dish(DishRoute)
}

private struct HistoryRow: View {
    let result: HistoryResult
    @ObservedObject var viewModel: HistoryViewModel

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(result.name)
                    .font(.journalRowName)
                    .foregroundStyle(.journalInk)
                if let location = viewModel.location(for: result) {
                    Text(location)
                        .font(.journalEyebrow)
                        .textCase(.uppercase)
                        .tracking(Typography.eyebrowTracking)
                        .foregroundStyle(.journalMuted)
                }
                Text(viewModel.subtitle(for: result))
                    .font(.caption)
                    .foregroundStyle(.journalMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(viewModel.averageText(for: result))
                .font(.journalScore)
                .foregroundStyle(.journalCobalt)
                .accessibilityLabel(Text("Average \(viewModel.averageText(for: result))"))
        }
        .padding(.vertical, Spacing.xxs)
        .accessibilityElement(children: .combine)
    }
}

/// Shows History inside a tab, as the app does, so the search field and serif controls match the device.
private struct HistoryPreviewHost: View {
    let container: ModelContainer

    init(seeded: Bool = true) {
        container = PreviewData.makeContainer(seeded: seeded)
        SystemControlAppearance.apply()
    }

    var body: some View {
        TabView {
            Tab("Search", systemImage: "magnifyingglass") {
                HistoryView(store: JournalStore(modelContext: container.mainContext))
            }
        }
        .tint(.journalCobalt)
        .modelContainer(container)
    }
}

#Preview("Results") {
    HistoryPreviewHost()
}

#Preview("Empty, accessibility size") {
    HistoryPreviewHost(seeded: false)
        .environment(\.dynamicTypeSize, .accessibility3)
}

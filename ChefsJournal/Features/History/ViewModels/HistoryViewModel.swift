import Combine
import Foundation

@MainActor
final class HistoryViewModel: ObservableObject {
    /// Every control edits this directly; the view re-queries whenever it changes, so filters apply as they're set.
    @Published var filter = HistoryFilter()
    @Published var isShowingFilters = false
    @Published private(set) var results: [HistoryResult] = []
    @Published private(set) var availableTags: [String] = DietaryTag.allCases.map(\.rawValue)

    // MARK: Query

    func refresh(visits: [VisitSnapshot], now: Date = .now) async {
        let currentFilter = filter
        let found = await Self.query(visits: visits, filter: currentFilter, now: now)
        // A newer search or filter replaced this one while it ran; its results would be stale.
        guard !Task.isCancelled else { return }
        results = found
        let usedTags = Set(visits.flatMap(\.dishes).flatMap(\.flags).map(\.tag))
        let presets = DietaryTag.allCases.map(\.rawValue)
        availableTags = presets + usedTags.subtracting(presets).sorted()
    }

    /// Runs off the main actor so typing in search stays smooth on large journals.
    private nonisolated static func query(visits: [VisitSnapshot], filter: HistoryFilter, now: Date) async -> [HistoryResult] {
        HistoryQueryEngine.results(restaurants: RestaurantSnapshot.grouping(visits), filter: filter, now: now)
    }

    // MARK: Filters

    func showFilters() {
        isShowingFilters = true
    }

    /// True when any filter or the sort differs from its default. Search and the segment aren't filters.
    var hasActiveFilters: Bool {
        filter != unfiltered
    }

    func resetFilters() {
        filter = unfiltered
    }

    private var unfiltered: HistoryFilter {
        HistoryFilter(segment: filter.segment, searchText: filter.searchText)
    }

    // MARK: Display strings

    /// The results header: names the average on each row when sorting by it, otherwise the sort.
    var sortLabel: LocalizedStringResource {
        filter.sort == .score ? averageLabel : Self.title(for: filter.sort)
    }

    private var averageLabel: LocalizedStringResource {
        switch filter.segment {
        case .restaurants: "Average Dish Score"
        case .dishes:
            switch filter.dishScore {
            case .taste: "Average Taste"
            case .price: "Average Price"
            case .quantity: "Average Quantity"
            }
        }
    }

    /// The line under a restaurant's name: its area or address, or nil when none was given.
    /// Dish rows name their restaurant in the subtitle instead.
    func location(for result: HistoryResult) -> String? {
        guard result.kind == .restaurant, !result.restaurantArea.isEmpty else { return nil }
        return result.restaurantArea
    }

    func subtitle(for result: HistoryResult, now: Date = .now) -> String {
        let lastText = String(localized: result.lastVisited.lastVisitedDescription(relativeTo: now))
        switch result.kind {
        case .restaurant:
            return String(localized: "\(result.visitCount) visits · Last visited \(lastText)")
        case .dish where result.restaurantArea.isEmpty:
            return String(localized: "\(result.restaurantName) · Ordered \(result.visitCount) times · \(lastText)")
        case .dish:
            return String(localized: "\(result.restaurantName), \(result.restaurantArea) · Ordered \(result.visitCount) times · \(lastText)")
        }
    }

    func averageText(for result: HistoryResult) -> String {
        result.average.map { ScoreFormatting.average($0) } ?? "—"
    }

    static func title(for lastVisited: HistoryFilter.LastVisited?) -> LocalizedStringResource {
        switch lastVisited {
        case nil: "Any time"
        case .oneWeek: "1+ week ago"
        case .threeWeeks: "3+ weeks ago"
        case .threeMonths: "3+ months ago"
        }
    }

    static func title(for sort: HistoryFilter.Sort) -> LocalizedStringResource {
        switch sort {
        case .score: "Highest average"
        case .recency: "Most recent"
        case .visits: "Most visits"
        }
    }

    static func title(for dishScore: HistoryFilter.DishScore) -> LocalizedStringResource {
        switch dishScore {
        case .taste: "Taste"
        case .price: "Price"
        case .quantity: "Quantity"
        }
    }
}

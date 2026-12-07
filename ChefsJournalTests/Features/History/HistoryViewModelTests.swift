import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct HistoryViewModelTests {
    @Test func refreshRunsQueryWithCurrentFilter() async throws {
        let now = Date.now
        let viewModel = HistoryViewModel()
        viewModel.filter.tag = DietaryTag.containsGluten.rawValue

        await viewModel.refresh(visits: try PreviewData.visitSnapshots(now: now), now: now)

        #expect(viewModel.results.map(\.name) == ["Bella Italia"])
    }

    @Test func locationShowsAreaOnlyForRestaurantsThatHaveOne() {
        let viewModel = HistoryViewModel()
        let withArea = Self.result(kind: .restaurant, area: "Downtown")

        #expect(viewModel.location(for: withArea) == "Downtown")
        #expect(viewModel.location(for: Self.result(kind: .restaurant, area: "")) == nil)
        #expect(viewModel.location(for: Self.result(kind: .dish, area: "Downtown")) == nil)
    }

    @Test func dishSubtitleNamesRestaurantArea() {
        let viewModel = HistoryViewModel()
        let subtitle = viewModel.subtitle(for: Self.result(kind: .dish, area: "Downtown"))
        #expect(subtitle.hasPrefix("Sakura Sushi, Downtown · Ordered 1 times"))
    }

    @Test func missingAverageShowsADash() {
        let viewModel = HistoryViewModel()
        #expect(viewModel.averageText(for: Self.result(kind: .restaurant, area: "", average: nil)) == "—")
        #expect(viewModel.averageText(for: Self.result(kind: .restaurant, area: "")) == "7.0")
    }

    private static func result(kind: HistoryResult.Kind, area: String, average: Double? = 7) -> HistoryResult {
        HistoryResult(id: UUID().uuidString, kind: kind, name: "Sakura Sushi", restaurantID: UUID(),
                      restaurantName: "Sakura Sushi", restaurantArea: area, visitCount: 1,
                      lastVisited: .now, average: average)
    }

    @Test(arguments: [
        (HistoryFilter.Segment.restaurants, HistoryFilter.DishScore.taste, "Average Dish Score"),
        (.restaurants, .price, "Average Dish Score"),
        (.dishes, .taste, "Average Taste"),
        (.dishes, .price, "Average Price"),
        (.dishes, .quantity, "Average Quantity"),
    ])
    func headerNamesTheAverageShown(segment: HistoryFilter.Segment, dishScore: HistoryFilter.DishScore, expected: String) {
        let viewModel = HistoryViewModel()
        viewModel.filter.segment = segment
        viewModel.filter.dishScore = dishScore

        #expect(String(localized: viewModel.sortLabel) == expected)
    }

    @Test func headerNamesSortWhenNotSortingByScore() {
        let viewModel = HistoryViewModel()
        viewModel.filter.sort = .visits

        #expect(String(localized: viewModel.sortLabel) == "Most visits")
    }

    @Test func searchAndSegmentDoNotCountAsFilters() {
        let viewModel = HistoryViewModel()
        viewModel.filter.searchText = "sushi"
        viewModel.filter.segment = .dishes

        #expect(!viewModel.hasActiveFilters)
        viewModel.filter.wouldOrderAgainOnly = true
        #expect(viewModel.hasActiveFilters)
    }

    @Test func resetClearsFiltersButKeepsSearchAndSegment() {
        let viewModel = HistoryViewModel()
        viewModel.filter.searchText = "sushi"
        viewModel.filter.segment = .dishes
        viewModel.filter.dishScore = .quantity
        viewModel.filter.sort = .visits
        viewModel.filter.lastVisitedOlderThan = .oneWeek
        viewModel.filter.tag = DietaryTag.containsGluten.rawValue

        viewModel.resetFilters()

        #expect(viewModel.filter == HistoryFilter(segment: .dishes, searchText: "sushi"))
        #expect(!viewModel.hasActiveFilters)
    }

    @Test func showFiltersPresentsSheet() {
        let viewModel = HistoryViewModel()
        #expect(!viewModel.isShowingFilters)
        viewModel.showFilters()
        #expect(viewModel.isShowingFilters)
    }
}

@MainActor
struct HistoryViewModelCancellationTests {
    @Test func cancelledRefreshDoesNotOverwriteResults() async throws {
        let snapshots = try PreviewData.visitSnapshots(now: .now)
        let viewModel = HistoryViewModel()

        let task = Task { await viewModel.refresh(visits: snapshots) }
        task.cancel()
        await task.value

        #expect(viewModel.results.isEmpty)
    }
}

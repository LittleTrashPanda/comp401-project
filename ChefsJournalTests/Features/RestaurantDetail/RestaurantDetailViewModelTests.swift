import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct RestaurantDetailViewModelTests {
    private let locale = Locale(identifier: "en_US")
    private let now = Date.now

    private func bella() throws -> [VisitSnapshot] {
        try PreviewData.visitSnapshots(now: now).filter { $0.restaurantName == "Bella Italia" }
    }

    @Test func bellaSummaryShowsSixVisitsAndAverage() throws {
        let display = RestaurantDetailViewModel.makeDisplay(from: try bella(), photos: [:], now: now, locale: locale)

        #expect(display.visitCountText == "6")
        #expect(display.averageDishScoreText == "7.7")
        #expect(display.lastVisitedText == "3 weeks ago")
        #expect(display.visits.count == 6)
    }

    @Test func eachVisitShowsItsOwnDishAverageAndComments() throws {
        let display = RestaurantDetailViewModel.makeDisplay(from: try bella(), photos: [:], now: now, locale: locale)
        let latest = try #require(display.visits.first)

        // Carbonara 8.3, Calzone 6.0 and Tiramisu 8.0, averaged.
        #expect(latest.dishAverageText == "7.4")
        #expect(latest.note == "Family dinner. Ask for the corner table.")
    }

    @Test func dishesAreOrderedBestFirst() throws {
        let display = RestaurantDetailViewModel.makeDisplay(from: try bella(), photos: [:], now: now, locale: locale)
        #expect(display.dishes.map(\.name) == ["Tiramisu", "Spaghetti Carbonara", "Calzone"])
    }

    @Test func visitsAreNewestFirst() throws {
        let display = RestaurantDetailViewModel.makeDisplay(from: try bella(), photos: [:], now: now, locale: locale)
        let dates = display.visits.map(\.date)
        #expect(dates == dates.sorted(by: >))
    }

    @Test func deletingOnlyVisitMarksRestaurantRemoved() throws {
        let journal = try TestJournal()
        let visit = try journal.store.saveNewVisit(Fixtures.visit())
        let viewModel = RestaurantDetailViewModel(store: journal.store)

        viewModel.requestDelete(visit)
        viewModel.confirmDelete(remainingVisitCount: 1)

        #expect(viewModel.didRemoveRestaurant)
        #expect(try journal.count(Restaurant.self) == 0)
    }
}

@MainActor
struct RestaurantDetailLocationTests {
    private func visit(area: String, location: RestaurantLocation?) -> VisitSnapshot {
        VisitSnapshot(date: .now, restaurantName: "Sakura Sushi", restaurantArea: area,
                      restaurantLocation: location)
    }

    @Test func areaShowsTownOfPinWhenLocationProvided() {
        let location = RestaurantLocation(coordinate: Coordinate(latitude: 40.7, longitude: -74.0), town: "Brooklyn")
        let display = RestaurantDetailViewModel.makeDisplay(from: [visit(area: "Downtown", location: location)], photos: [:], now: .now)
        #expect(display.area == "Brooklyn")
        #expect(display.location == location)
    }

    @Test func areaFallsBackWithoutLocation() {
        let display = RestaurantDetailViewModel.makeDisplay(from: [visit(area: "Downtown", location: nil)], photos: [:], now: .now)
        #expect(display.area == "Downtown")
        #expect(display.location == nil)
    }

    @Test func areaFallsBackWhenTownIsUnknown() {
        let location = RestaurantLocation(coordinate: Coordinate(latitude: 0, longitude: 0), town: "")
        let display = RestaurantDetailViewModel.makeDisplay(from: [visit(area: "Downtown", location: location)], photos: [:], now: .now)
        #expect(display.area == "Downtown")
    }

    @Test func savingLocationUpdatesRestaurant() throws {
        let journal = try TestJournal()
        let restaurant = try #require(try journal.store.saveNewVisit(Fixtures.visit()).restaurant)
        let viewModel = RestaurantDetailViewModel(store: journal.store)
        let location = RestaurantLocation(coordinate: Coordinate(latitude: 40.7, longitude: -74.0), town: "Brooklyn")

        viewModel.saveLocation(location, for: restaurant)

        #expect(restaurant.location == location)
        #expect(viewModel.errorMessage == nil)
    }
}

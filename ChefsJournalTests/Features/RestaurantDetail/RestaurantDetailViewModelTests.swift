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

    @Test func dishesComeFromTheViewedVisitOnly() throws {
        let visits = try bella()
        let older = try #require(visits.sorted { $0.date > $1.date }.dropFirst(2).first)

        let display = RestaurantDetailViewModel.makeDisplay(from: visits, photos: [:], selectedVisitID: older.id,
                                                            now: now, locale: locale)

        #expect(display.currentVisitID == older.id)
        #expect(display.dishes.map(\.name) == ["Spaghetti Carbonara"])
        #expect(display.currentVisitDateText == older.date.formatted(.dateTime.day().month(.abbreviated).year().locale(locale)))
    }

    @Test func viewedVisitLeadsThenTheRestNewestFirst() throws {
        let visits = try bella()
        let newestFirst = visits.sorted { $0.date > $1.date }
        let viewed = newestFirst[3]

        let display = RestaurantDetailViewModel.makeDisplay(from: visits, photos: [:], selectedVisitID: viewed.id,
                                                            now: now, locale: locale)

        #expect(display.visits.map(\.id) == [viewed.id] + newestFirst.map(\.id).filter { $0 != viewed.id })
        #expect(display.visits.map(\.isCurrent) == [true, false, false, false, false, false])
    }

    @Test func missingOrUnknownVisitFallsBackToTheLatest() throws {
        let visits = try bella()
        let latest = try #require(visits.max { $0.date < $1.date })

        let display = RestaurantDetailViewModel.makeDisplay(from: visits, photos: [:], selectedVisitID: UUID(),
                                                            now: now, locale: locale)

        #expect(display.currentVisitID == latest.id)
        #expect(display.visits.first?.id == latest.id)
    }

    @Test func visitWithNoDishesSaysSo() {
        let empty = VisitSnapshot(date: now, restaurantName: "Corner Café")
        let display = RestaurantDetailViewModel.makeDisplay(from: [empty], photos: [:], now: now, locale: locale)
        #expect(display.dishes.isEmpty)
        #expect(display.currentVisitHasNoDishes)
    }

    @Test func selectingAVisitResetsTheDishFilter() {
        let viewModel = RestaurantDetailViewModel(store: MockJournalStore())
        viewModel.dishFilter = .tag(DietaryTag.containsGluten.rawValue)
        let visitID = UUID()

        viewModel.selectVisit(visitID)

        #expect(viewModel.selectedVisitID == visitID)
        #expect(viewModel.dishFilter == .all)
    }

    @Test func deletionPromptNamesThePlaceAndCountsWhatGoes() throws {
        let display = RestaurantDetailViewModel.makeDisplay(from: try bella(), photos: [:], now: now, locale: locale)

        let prompt = RestaurantDetailViewModel.deletionPrompt(for: display, locale: locale)

        #expect(prompt.title == "Delete Bella Italia – Midtown?")
        #expect(prompt.message == "This deletes 6 visits and 10 dish entries, including their photos and notes. This can't be undone.")
    }

    @Test func deletionPromptUsesSingularsForOneOfEach() {
        let visit = VisitSnapshot(date: now, restaurantName: "Corner Café",
                                  dishes: [DishSnapshot(name: "Latte", tasteScore: 8, priceScore: 7, quantityScore: 6)])
        let display = RestaurantDetailViewModel.makeDisplay(from: [visit], photos: [:], now: now, locale: locale)

        let prompt = RestaurantDetailViewModel.deletionPrompt(for: display, locale: locale)

        #expect(prompt.title == "Delete Corner Café?")
        #expect(prompt.message == "This deletes 1 visit and 1 dish entry, including their photos and notes. This can't be undone.")
    }

    @Test func confirmingRestaurantDeletionDeletesAndLeavesThePage() throws {
        let journal = try TestJournal()
        let visit = try journal.store.saveNewVisit(Fixtures.visit())
        let viewModel = RestaurantDetailViewModel(store: journal.store)

        viewModel.requestDeleteRestaurant(visit.restaurant)
        viewModel.confirmDeleteRestaurant()

        #expect(viewModel.restaurantPendingDeletion == nil)
        #expect(viewModel.didRemoveRestaurant)
        #expect(try journal.count(Restaurant.self) == 0)
    }

    @Test func cancellingRestaurantDeletionKeepsIt() throws {
        let store = MockJournalStore()
        let viewModel = RestaurantDetailViewModel(store: store)
        viewModel.requestDeleteRestaurant(Restaurant(name: "Sakura Sushi"))

        viewModel.restaurantPendingDeletion = nil
        viewModel.confirmDeleteRestaurant()

        #expect(store.deletedRestaurants.isEmpty)
        #expect(!viewModel.didRemoveRestaurant)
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

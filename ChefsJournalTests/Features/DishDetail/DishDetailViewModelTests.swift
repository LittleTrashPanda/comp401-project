import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct DishDetailViewModelTests {
    private let locale = Locale(identifier: "en_US")
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let butlerID = UUID()
    private let washingtonID = UUID()

    /// Burritos at two Chipotle locations, plus one at a different restaurant.
    private func visits() -> [VisitSnapshot] {
        let older = now.addingTimeInterval(-86_400 * 30)
        return [
            VisitSnapshot(date: older, restaurantID: butlerID, restaurantName: "Chipotle", restaurantArea: "Butler",
                          dishes: [DishSnapshot(name: "Burrito", tasteScore: 7, priceScore: 9, quantityScore: 4, note: "Extra salsa",
                                                date: older, restaurantID: butlerID, restaurantName: "Chipotle",
                                                restaurantArea: "Butler")]),
            VisitSnapshot(date: now, restaurantID: washingtonID, restaurantName: "Chipotle", restaurantArea: "Washington",
                          dishes: [DishSnapshot(name: "burrito", tasteScore: 8, priceScore: 6, quantityScore: 7, wouldOrderAgain: true,
                                                hasPhoto: true, date: now, restaurantID: washingtonID,
                                                restaurantName: "Chipotle", restaurantArea: "Washington")]),
            VisitSnapshot(date: now, restaurantID: UUID(), restaurantName: "Qdoba",
                          dishes: [DishSnapshot(name: "Burrito", tasteScore: 1, priceScore: 1, quantityScore: 1, date: now,
                                                restaurantName: "Qdoba")]),
        ]
    }

    private func display() throws -> DishDetailDisplay {
        let route = DishRoute(restaurantName: "chipotle ", dishName: "Burrito")
        return try #require(DishDetailViewModel.makeDisplay(from: visits(), route: route, now: now, locale: locale))
    }

    @Test func includesEveryLocationOfTheRestaurantOnly() throws {
        let display = try display()

        #expect(display.entries.count == 2)
        #expect(display.averageTasteText == "7.5")
        #expect(display.averagePriceText == "7.5")
        #expect(display.averageQuantityText == "5.5")
        #expect(display.restaurantName == "Chipotle")
    }

    @Test func entriesAreNewestFirstAndNameTheirLocation() throws {
        let entries = try display().entries

        #expect(entries.map(\.placeTitle) == ["Chipotle – Washington", "Chipotle – Butler"])
        #expect(entries.map(\.note) == ["", "Extra salsa"])
        #expect(entries.first?.wouldOrderAgain == true)
    }

    @Test func galleryShowsOnlyEntriesWithPhotos() throws {
        #expect(try display().photoEntries.map(\.placeTitle) == ["Chipotle – Washington"])
    }

    @Test func placeTitleIsJustTheNameWithoutALocation() {
        #expect(DishDetailViewModel.placeTitle(name: "Qdoba", area: "") == "Qdoba")
    }

    @Test func compareGroupsLocationsUnderOneRestaurant() throws {
        let comparison = try display().comparison

        #expect(comparison.map(\.restaurantName).sorted() == ["Chipotle", "Qdoba"])
        #expect(comparison.first { $0.isCurrent }?.restaurantName == "Chipotle")
    }

    @Test func compareRowOpensThatRestaurantsLatestEntry() throws {
        let viewModel = DishDetailViewModel(store: MockJournalStore())
        let snapshots = visits()
        let display = try #require(DishDetailViewModel.makeDisplay(
            from: snapshots, route: DishRoute(restaurantName: "Chipotle", dishName: "Burrito"), now: now, locale: locale))
        let qdoba = try #require(display.comparison.first { $0.restaurantName == "Qdoba" })
        let qdobaEntryID = try #require(snapshots.first { $0.restaurantName == "Qdoba" }?.dishes.first?.id)

        viewModel.select(qdoba)

        #expect(qdoba.latestEntryID == qdobaEntryID)
        #expect(viewModel.selectedEntry?.id == qdobaEntryID)
    }

    @Test func compareCountsEveryEntryAtEachRestaurant() throws {
        let counts = Dictionary(uniqueKeysWithValues: try display().comparison.map { ($0.restaurantName, $0.entryCount) })
        #expect(counts == ["Chipotle": 2, "Qdoba": 1])
    }

    @Test func viewAllOpensOtherRestaurantsPageAfterSheetCloses() throws {
        let viewModel = DishDetailViewModel(store: MockJournalStore())
        let route = DishRoute(restaurantName: "Qdoba", dishName: "Burrito")
        let chipotleEntry = try #require(try display().entries.first)
        viewModel.select(chipotleEntry)

        #expect(viewModel.isFromOtherRestaurant(chipotleEntry, route: route))
        viewModel.viewAllEntries(at: chipotleEntry)
        #expect(viewModel.selectedEntry == nil)
        #expect(viewModel.otherRestaurantRoute == nil)

        viewModel.entrySheetDidClose()
        #expect(viewModel.otherRestaurantRoute == DishRoute(restaurantName: "Chipotle", dishName: "burrito"))
    }

    @Test func entriesFromThisRestaurantHaveNoViewAll() throws {
        let viewModel = DishDetailViewModel(store: MockJournalStore())
        let entry = try #require(try display().entries.first)
        #expect(!viewModel.isFromOtherRestaurant(entry, route: DishRoute(restaurantName: "CHIPOTLE", dishName: "Burrito")))
    }

    @Test func flagsAreListedOnceWithEveryoneTheyAffect() {
        let eliza = DinerReference(id: UUID(), name: "Eliza")
        let liam = DinerReference(id: UUID(), name: "Liam")
        let instances = [
            DishSnapshot(flags: [FlagSnapshot(tag: DietaryTag.containsGluten.rawValue, problemFor: [eliza]),
                                 FlagSnapshot(tag: DietaryTag.spicy.rawValue, problemFor: [])]),
            DishSnapshot(flags: [FlagSnapshot(tag: DietaryTag.containsGluten.rawValue, problemFor: [liam, eliza])]),
        ]

        let texts = DishDetailViewModel.flagTexts(for: instances, locale: locale)

        #expect(texts == ["Contains gluten (Eliza and Liam)", "Spicy"])
    }

    @Test func dishWithoutFlagsHasNone() throws {
        #expect(try display().flagTexts.isEmpty)
    }

    @Test func unknownDishGivesNoDisplay() {
        let route = DishRoute(restaurantName: "Chipotle", dishName: "Ramen")
        #expect(DishDetailViewModel.makeDisplay(from: visits(), route: route, now: now, locale: locale) == nil)
    }

    @Test func selectingAnEntryOpensItsSheet() throws {
        let viewModel = DishDetailViewModel(store: MockJournalStore())
        let entry = try #require(try display().entries.first)

        viewModel.select(entry)

        #expect(viewModel.selectedEntry?.id == entry.id)
    }
}

@MainActor
struct DishDetailCompareTests {
    @Test func californiaRollCompareListsTokyoThenCurrentSakura() throws {
        let now = Date.now
        let visits = try PreviewData.visitSnapshots(now: now)
        let display = try #require(DishDetailViewModel.makeDisplay(
            from: visits, route: DishRoute(restaurantName: "Sakura Sushi", dishName: "California Roll"), now: now))

        #expect(display.comparison.map(\.restaurantName) == ["Tokyo House", "Sakura Sushi"])
        #expect(display.comparison.last?.isCurrent == true)
        #expect(display.entries.map(\.tasteScore) == [7])
    }
}

import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct HistoryQueryEngineTests {
    private let now = Date.now

    private func results(_ filter: HistoryFilter) throws -> [HistoryResult] {
        let visits = try PreviewData.visitSnapshots(now: now)
        return HistoryQueryEngine.results(restaurants: RestaurantSnapshot.grouping(visits), filter: filter, now: now)
    }

    @Test func restaurantsAverageExperienceWhateverTheDishScore() throws {
        var filter = HistoryFilter()
        filter.searchText = "Hearthside"
        filter.dishScore = .value

        let found = try results(filter)

        #expect(found.map(\.name) == ["Hearthside Steakhouse"])
        #expect(found.first?.visitCount == 5)
        #expect(found.first?.average == 8.6)
    }

    @Test func threeMonthsExcludesRestaurantsVisitedSince() {
        let recent = VisitSnapshot(date: now.addingTimeInterval(-86_400 * 30), experienceScore: 8,
                                   restaurantID: UUID(), restaurantName: "Recent")
        let old = VisitSnapshot(date: now.addingTimeInterval(-86_400 * 100), experienceScore: 8,
                                restaurantID: UUID(), restaurantName: "Old")
        var filter = HistoryFilter()
        filter.lastVisitedOlderThan = .threeMonths

        let found = HistoryQueryEngine.results(restaurants: RestaurantSnapshot.grouping([recent, old]), filter: filter, now: now)

        #expect(found.map(\.name) == ["Old"])
    }

    @Test func searchIgnoresNoteText() throws {
        var filter = HistoryFilter()
        filter.searchText = "TAKE-OUT"
        #expect(try results(filter).isEmpty)
        filter.segment = .dishes
        filter.searchText = "Generous portion"
        #expect(try results(filter).isEmpty)
    }

    @Test func restaurantSearchMatchesDishNames() throws {
        var filter = HistoryFilter()
        filter.searchText = "ribeye"
        #expect(try results(filter).map(\.name) == ["Hearthside Steakhouse"])
    }

    @Test func searchMatchesArea() throws {
        var filter = HistoryFilter()
        filter.searchText = "riverside"
        #expect(try results(filter).map(\.name) == ["Hearthside Steakhouse"])
    }

    @Test func sameNameAtTwoAreasGivesTwoRestaurantResults() {
        let downtownID = UUID()
        let uptownID = UUID()
        let visits = [
            VisitSnapshot(date: now, experienceScore: 8, restaurantID: downtownID,
                          restaurantName: "Sakura Sushi", restaurantArea: "Downtown"),
            VisitSnapshot(date: now, experienceScore: 6, restaurantID: downtownID,
                          restaurantName: "Sakura Sushi", restaurantArea: "Downtown"),
            VisitSnapshot(date: now, experienceScore: 4, restaurantID: uptownID,
                          restaurantName: "Sakura Sushi", restaurantArea: "Uptown"),
        ]

        let found = HistoryQueryEngine.results(restaurants: RestaurantSnapshot.grouping(visits),
                                               filter: HistoryFilter(), now: now)

        #expect(found.map(\.restaurantArea) == ["Downtown", "Uptown"])
        #expect(found.map(\.visitCount) == [2, 1])
    }

    @Test func searchIsDiacriticInsensitive() throws {
        var filter = HistoryFilter()
        filter.searchText = "tíramisu"
        #expect(try results(filter).map(\.name) == ["Bella Italia"])
    }

    @Test func sortByVisitsPutsBellaFirst() throws {
        var filter = HistoryFilter()
        filter.sort = .visits
        #expect(try results(filter).first?.name == "Bella Italia")
    }

    @Test func sortByScorePutsHearthsideFirst() throws {
        #expect(try results(HistoryFilter()).first?.name == "Hearthside Steakhouse")
    }

    @Test func dishSegmentFiltersByTag() throws {
        var filter = HistoryFilter()
        filter.segment = .dishes
        filter.tag = DietaryTag.containsGluten.rawValue
        let found = try results(filter)
        #expect(found.map(\.name) == ["Calzone"])
        #expect(found.first?.restaurantName == "Bella Italia")
    }

    @Test func wouldOrderAgainOnlyExcludesCalzone() throws {
        var filter = HistoryFilter()
        filter.segment = .dishes
        filter.wouldOrderAgainOnly = true
        let names = try results(filter).map(\.name)
        #expect(!names.contains("Calzone"))
        #expect(names.contains("Tiramisu"))
    }

    @Test func dishesAtDifferentRestaurantsStaySeparate() throws {
        var filter = HistoryFilter()
        filter.segment = .dishes
        filter.searchText = "California"
        #expect(try results(filter).map(\.restaurantName).sorted() == ["Sakura Sushi", "Tokyo House"])
    }

    @Test func dishScoreChoosesTasteOrValue() throws {
        var filter = HistoryFilter()
        filter.segment = .dishes
        filter.searchText = "Ribeye"
        #expect(try results(filter).first?.average == 9.0)
        filter.dishScore = .value
        #expect(try results(filter).first?.average == 7.0)
    }

    @Test func emptyJournalReturnsNoResults() {
        #expect(HistoryQueryEngine.results(restaurants: [], filter: HistoryFilter(), now: now).isEmpty)
    }
}

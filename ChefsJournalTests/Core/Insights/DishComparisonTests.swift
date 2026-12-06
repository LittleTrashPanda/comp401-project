import Foundation
import Testing
@testable import ChefsJournal

struct DishComparisonTests {
    private let sakura = UUID()
    private let tokyo = UUID()
    private let oct12 = Date(timeIntervalSince1970: 1_791_763_200)
    private let nov6 = Date(timeIntervalSince1970: 1_793_923_200)

    private var dishes: [DishSnapshot] {
        [
            DishSnapshot(name: "California Roll", tasteScore: 8, priceScore: 6, quantityScore: 4, date: oct12, restaurantID: tokyo, restaurantName: "Tokyo House"),
            DishSnapshot(name: "California Roll", tasteScore: 5, priceScore: 5, quantityScore: 8, date: oct12.addingTimeInterval(-86_400 * 30),
                         restaurantID: sakura, restaurantName: "Sakura Sushi"),
            DishSnapshot(name: "California Roll", tasteScore: 7, priceScore: 9, quantityScore: 3, date: nov6, restaurantID: sakura, restaurantName: "Sakura Sushi"),
            DishSnapshot(name: "Miso Soup", tasteScore: 6, priceScore: 6, quantityScore: 6, date: nov6, restaurantID: sakura, restaurantName: "Sakura Sushi"),
        ]
    }

    @Test func matchesTrimmedCaseInsensitiveNameAndUsesLatestPerRestaurant() {
        let rows = DishComparison.rows(for: "california roll ", currentRestaurantName: "Sakura Sushi", dishes: dishes)

        #expect(rows.map(\.restaurantName) == ["Tokyo House", "Sakura Sushi"])
        #expect(rows.map(\.tasteScore) == [8, 7])
        #expect(rows.map(\.priceScore) == [6, 9])
        #expect(rows.map(\.quantityScore) == [4, 3])
        #expect(rows.map(\.isCurrent) == [false, true])
    }

    @Test func rowsShowLastVisitScoresWithAveragesOfEveryVisit() throws {
        let rows = DishComparison.rows(for: "California Roll", currentRestaurantName: "Sakura Sushi", dishes: dishes)
        let sakuraRow = try #require(rows.first { $0.restaurantName == "Sakura Sushi" })

        #expect(sakuraRow.tasteScore == 7)
        #expect(sakuraRow.priceScore == 9)
        #expect(sakuraRow.quantityScore == 3)
        #expect(sakuraRow.averageTaste == 6.0)
        #expect(sakuraRow.averagePrice == 7.0)
        #expect(sakuraRow.averageQuantity == 5.5)
        #expect(sakuraRow.entryCount == 2)
    }

    @Test func noMatchGivesEmptyArray() {
        #expect(DishComparison.rows(for: "Ramen", currentRestaurantName: "Sakura Sushi", dishes: dishes).isEmpty)
    }

    @Test func seededCaliforniaRollComparesTokyoAndSakura() async throws {
        let visits = try await PreviewData.visitSnapshots(now: .now)
        let rows = DishComparison.rows(for: "California Roll", currentRestaurantName: "Sakura Sushi", dishes: visits.flatMap(\.dishes))
        #expect(rows.map(\.restaurantName) == ["Tokyo House", "Sakura Sushi"])
        #expect(rows.first?.tasteScore == 8)
        #expect(rows.first?.priceScore == 6)
        #expect(rows.first?.quantityScore == 7)
    }
}

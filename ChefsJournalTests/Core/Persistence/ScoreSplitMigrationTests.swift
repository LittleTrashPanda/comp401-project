import Foundation
import SwiftData
import Testing
@testable import ChefsJournal

@MainActor
struct ScoreSplitMigrationTests {
    /// A dish as it looks after the lightweight migration: the old value score is now its price, quantity unset.
    private func insertLegacyDish(price: Int, quantity: Int = ScoreRange.unset, in journal: TestJournal) -> DishEntry {
        let dish = DishEntry(name: "Calzone", tasteScore: 7, priceScore: price, quantityScore: quantity,
                             wouldOrderAgain: false, note: "", position: 0)
        journal.context.insert(dish)
        return dish
    }

    @Test func legacyDishGetsItsOldValueAsQuantity() throws {
        let journal = try TestJournal()
        let dish = insertLegacyDish(price: 6, in: journal)

        let filled = try ScoreSplitMigration.fillMissingQuantityScores(in: journal.context)

        #expect(filled == 1)
        #expect(dish.priceScore == 6)
        #expect(dish.quantityScore == 6)
    }

    @Test func dishesScoredAfterTheSplitAreLeftAlone() throws {
        let journal = try TestJournal()
        let dish = insertLegacyDish(price: 6, quantity: 9, in: journal)

        #expect(try ScoreSplitMigration.fillMissingQuantityScores(in: journal.context) == 0)
        #expect(dish.quantityScore == 9)
    }

    @Test func runningAgainFindsNothingToDo() throws {
        let journal = try TestJournal()
        _ = insertLegacyDish(price: 4, in: journal)

        try ScoreSplitMigration.fillMissingQuantityScores(in: journal.context)

        #expect(try ScoreSplitMigration.fillMissingQuantityScores(in: journal.context) == 0)
    }
}

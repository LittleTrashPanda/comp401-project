import Foundation
import SwiftData

/// Dishes logged before "value" was split into price and quantity have their old value as the price
/// score (see `DishEntry.priceScore`) and no quantity score. This gives them the old value for quantity too,
/// so their averages don't change and editing them doesn't demand a new score.
@MainActor
enum ScoreSplitMigration {
    /// Returns how many dishes were filled in. Running it again finds nothing to do.
    @discardableResult
    static func fillMissingQuantityScores(in context: ModelContext) throws -> Int {
        let unset = ScoreRange.unset
        let descriptor = FetchDescriptor<DishEntry>(
            predicate: #Predicate { $0.quantityScore == unset && $0.priceScore != unset }
        )
        let dishes = try context.fetch(descriptor)
        guard !dishes.isEmpty else { return 0 }
        for dish in dishes {
            dish.quantityScore = dish.priceScore
        }
        try context.save()
        return dishes.count
    }
}

import Foundation
import SwiftData

@Model
final class DishEntry {
    var id: UUID = UUID()
    var name: String = ""
    var tasteScore: Int = 0
    /// Stored under the old "value" score's name, so dishes logged before the split keep it as their price score.
    @Attribute(originalName: "valueScore") var priceScore: Int = 0
    /// Zero on dishes logged before the split until `ScoreSplitMigration` fills it in.
    var quantityScore: Int = 0
    var wouldOrderAgain: Bool = false
    var note: String = ""
    /// Position within the visit, so dishes keep the order they were logged in.
    var position: Int = 0
    @Attribute(.externalStorage) var photoData: Data?
    var visit: Visit?
    var orderedBy: Diner?

    @Relationship(deleteRule: .cascade, inverse: \DietaryFlag.dish)
    var flags: [DietaryFlag]? = []

    init(name: String, tasteScore: Int, priceScore: Int, quantityScore: Int, wouldOrderAgain: Bool, note: String,
         position: Int) {
        self.name = name
        self.tasteScore = tasteScore
        self.priceScore = priceScore
        self.quantityScore = quantityScore
        self.wouldOrderAgain = wouldOrderAgain
        self.note = note
        self.position = position
    }
}

import Foundation

/// A dish at every location of one restaurant, ready to display.
struct DishDetailDisplay: Equatable {
    let name: String
    let restaurantName: String
    let averageTasteText: String
    let averagePriceText: String
    let averageQuantityText: String
    let lastOrderedText: String
    /// Allergens and other dietary flags marked on any entry, e.g. "Contains gluten (Eliza)". Empty when none.
    let flagTexts: [String]
    /// Every time the dish was ordered, newest first.
    let entries: [DishEntryDisplay]
    /// The same dish at every restaurant, for the Compare table.
    let comparison: [ComparisonRow]

    /// Entries with a photo, newest first, for the gallery.
    var photoEntries: [DishEntryDisplay] { entries.filter(\.hasPhoto) }
}

/// One time the dish was ordered.
struct DishEntryDisplay: Identifiable, Equatable {
    let id: UUID
    let dishName: String
    let restaurantName: String
    let date: Date
    /// "Chipotle – Butler", or just "Chipotle" when no location was given.
    let placeTitle: String
    let note: String
    let tasteScore: Int
    let priceScore: Int
    let quantityScore: Int
    let wouldOrderAgain: Bool
    let hasPhoto: Bool
    let orderedByName: String?
    let tagTitles: [String]
}

/// Which entry's sheet is open: one on this page, or another restaurant's from Compare.
/// Holds only the ID so the sheet always shows the latest saved data.
struct DishEntrySelection: Identifiable, Hashable {
    let id: UUID
}

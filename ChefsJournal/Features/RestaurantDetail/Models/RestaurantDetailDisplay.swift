import Foundation

struct RestaurantDetailDisplay {
    let name: String
    /// The town of the pinned location when there is one, otherwise the area typed in.
    let area: String
    let location: RestaurantLocation?
    let visitCountText: String
    /// Every dish entry across every visit, for the delete confirmation.
    let dishEntryCount: Int
    /// Every dish at the restaurant, each dish's own average averaged, e.g. "7.8"; "—" with no dishes.
    let averageDishScoreText: String
    let lastVisitedText: String
    let headsUpLines: [HeadsUpLine]
    /// The visit being viewed: the one opened from the Journal, or the latest. Nil with no visits.
    let currentVisitID: UUID?
    /// e.g. "Nov 15, 2026", naming the visit the Dishes section belongs to.
    let currentVisitDateText: String
    /// True when the viewed visit has no dishes left, as opposed to a filter hiding them.
    let currentVisitHasNoDishes: Bool
    let filterChips: [DishFilterChip]
    /// The viewed visit's dishes, best first.
    let dishes: [RestaurantDishRow]
    /// The viewed visit first, then every other visit newest first.
    let visits: [RestaurantVisitRow]
}

struct RestaurantDishRow: Identifiable {
    let id: UUID
    let name: String
    let tasteScore: Int
    let priceScore: Int
    let quantityScore: Int
    let wouldOrderAgain: Bool
    let photoData: Data?
}

struct RestaurantVisitRow: Identifiable {
    let id: UUID
    let date: Date
    let visitTypeText: String
    /// True for the visit whose dishes the page is showing.
    let isCurrent: Bool
    /// The visit's dish average, e.g. "7.3"; nil when no dishes were logged.
    let dishAverageText: String?
    /// The visit's comments about the restaurant.
    let note: String
    let dishNames: String
}

/// The wording of the "Delete Restaurant" confirmation.
struct RestaurantDeletionPrompt: Equatable {
    let title: String
    let message: String
}

/// A visit opened for editing in the New Visit sheet.
struct VisitEditContext: Identifiable {
    let id = UUID()
    let visit: Visit
    let draft: VisitDraft
}

struct DishFilterChip: Identifiable, Hashable {
    let filter: RestaurantDishFilter
    let title: String

    var id: RestaurantDishFilter { filter }
}

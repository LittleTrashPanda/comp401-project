import Foundation

struct RestaurantDetailDisplay {
    let name: String
    /// The town of the pinned location when there is one, otherwise the area typed in.
    let area: String
    let location: RestaurantLocation?
    let visitCountText: String
    let averageExperienceText: String
    let lastVisitedText: String
    let latestExperience: Int?
    /// Experience scores oldest first, for the chart.
    let experiencePoints: [ScoreChartView.Point]
    let trend: Trend?
    let headsUpLines: [String]
    let filterChips: [DishFilterChip]
    let dishes: [RestaurantDishRow]
    /// Newest first.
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
    let experienceScore: Int
    let note: String
    let dishNames: String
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

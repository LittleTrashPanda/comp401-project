import Foundation

struct RestaurantSummary: Sendable, Equatable {
    let visitCount: Int
    /// Every dish's own average, averaged across all of the restaurant's dishes. Nil with no dishes.
    let averageDishScore: Double?
    let lastVisited: Date?
    /// The latest instance of each dish, best first.
    let bestDishes: [DishSnapshot]
}

enum RestaurantStatsCalculator {
    static func summary(for visits: [VisitSnapshot]) -> RestaurantSummary {
        RestaurantSummary(
            visitCount: visits.count,
            averageDishScore: dishAverage(of: visits.flatMap(\.dishes)),
            lastVisited: visits.map(\.date).max(),
            bestDishes: rankedLatestDishes(visits.flatMap(\.dishes))
        )
    }

    /// The latest instance per dish name, ranked by taste, then value, then most recent.
    static func rankedLatestDishes(_ dishes: [DishSnapshot]) -> [DishSnapshot] {
        rankedBestFirst(latestInstances(of: dishes))
    }

    /// Best first: taste, then price, then quantity, then most recent.
    static func rankedBestFirst(_ dishes: [DishSnapshot]) -> [DishSnapshot] {
        dishes.sorted(by: isRankedHigher)
    }

    static func latestInstances(of dishes: [DishSnapshot]) -> [DishSnapshot] {
        Dictionary(grouping: dishes, by: \.matchingKey).values.compactMap { instances in
            instances.max { $0.date < $1.date }
        }
    }

    /// A visit's dish score: each dish's own average, averaged across the dishes. Nil with no dishes.
    static func dishAverage(of dishes: [DishSnapshot]) -> Double? {
        guard !dishes.isEmpty else { return nil }
        return dishes.map(\.averageScore).reduce(0, +) / Double(dishes.count)
    }

    static func average(of scores: [Int]) -> Double? {
        guard !scores.isEmpty else { return nil }
        return Double(scores.reduce(0, +)) / Double(scores.count)
    }

    private static func isRankedHigher(_ lhs: DishSnapshot, _ rhs: DishSnapshot) -> Bool {
        if lhs.tasteScore != rhs.tasteScore { return lhs.tasteScore > rhs.tasteScore }
        if lhs.priceScore != rhs.priceScore { return lhs.priceScore > rhs.priceScore }
        if lhs.quantityScore != rhs.quantityScore { return lhs.quantityScore > rhs.quantityScore }
        if lhs.date != rhs.date { return lhs.date > rhs.date }
        return lhs.name < rhs.name
    }
}

import Foundation

/// One restaurant's take on a dish, for the Compare table: the last visit's scores, with averages across
/// every visit. All locations of a restaurant share a row.
struct ComparisonRow: Identifiable, Sendable, Hashable {
    /// The latest entry at this restaurant, opened when the row is tapped.
    let latestEntryID: UUID
    let restaurantName: String
    /// How many times the dish was ordered there; the row shows the latest.
    let entryCount: Int
    let date: Date
    let tasteScore: Int
    let priceScore: Int
    let quantityScore: Int
    let averageTaste: Double
    let averagePrice: Double
    let averageQuantity: Double
    let isCurrent: Bool

    var id: String { restaurantName.matchingKey }
}

enum DishComparison {
    /// The latest instance of `dishName` at each restaurant name, oldest order first.
    static func rows(for dishName: String, currentRestaurantName: String, dishes: [DishSnapshot]) -> [ComparisonRow] {
        let key = dishName.matchingKey
        let currentKey = currentRestaurantName.matchingKey
        let matches = dishes.filter { $0.matchingKey == key }
        return Dictionary(grouping: matches, by: \.restaurantName.matchingKey).values
            .compactMap { instances in row(for: instances, currentKey: currentKey) }
            .sorted { $0.date < $1.date }
    }

    private static func row(for instances: [DishSnapshot], currentKey: String) -> ComparisonRow? {
        guard let latest = instances.max(by: { $0.date < $1.date }),
              let averageTaste = RestaurantStatsCalculator.average(of: instances.map(\.tasteScore)),
              let averagePrice = RestaurantStatsCalculator.average(of: instances.map(\.priceScore)),
              let averageQuantity = RestaurantStatsCalculator.average(of: instances.map(\.quantityScore)) else { return nil }
        return ComparisonRow(latestEntryID: latest.id, restaurantName: latest.restaurantName,
                             entryCount: instances.count, date: latest.date,
                             tasteScore: latest.tasteScore, priceScore: latest.priceScore,
                             quantityScore: latest.quantityScore, averageTaste: averageTaste,
                             averagePrice: averagePrice, averageQuantity: averageQuantity,
                             isCurrent: latest.restaurantName.matchingKey == currentKey)
    }
}

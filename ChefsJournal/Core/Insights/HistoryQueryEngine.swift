import Foundation

/// Answers History questions such as "dine-in, not visited in 3 weeks" from value snapshots.
enum HistoryQueryEngine {
    static func results(restaurants: [RestaurantSnapshot], filter: HistoryFilter, now: Date,
                        calendar: Calendar = .current) -> [HistoryResult] {
        let candidates = switch filter.segment {
        case .restaurants: restaurantResults(restaurants, filter: filter)
        case .dishes: dishResults(restaurants, filter: filter)
        }
        let filtered = candidates.filter { passesThresholds($0, filter: filter, now: now, calendar: calendar) }
        return sort(filtered, by: filter.sort)
    }

    // MARK: Restaurants

    private static func restaurantResults(_ restaurants: [RestaurantSnapshot], filter: HistoryFilter) -> [HistoryResult] {
        restaurants.compactMap { restaurant in
            guard let lastVisited = restaurant.visits.map(\.date).max(),
                  matchesSearch(restaurant, text: filter.searchText),
                  matchesAttributes(restaurant.visits, dishes: restaurant.dishes, filter: filter) else { return nil }
            // A restaurant whose dishes were all deleted still has visits, so it stays listed without an average.
            let average = RestaurantStatsCalculator.dishAverage(of: restaurant.dishes)
            return HistoryResult(
                id: restaurant.id.uuidString, kind: .restaurant, name: restaurant.name,
                restaurantID: restaurant.id, restaurantName: restaurant.name, restaurantArea: restaurant.area,
                visitCount: restaurant.visits.count, lastVisited: lastVisited, average: average
            )
        }
    }

    private static func matchesSearch(_ restaurant: RestaurantSnapshot, text: String) -> Bool {
        let query = text.trimmed
        guard !query.isEmpty else { return true }
        let haystacks = [restaurant.name, restaurant.area] + restaurant.dishes.map(\.name)
        return haystacks.contains { $0.localizedStandardContains(query) }
    }

    private static func matchesAttributes(_ visits: [VisitSnapshot], dishes: [DishSnapshot], filter: HistoryFilter) -> Bool {
        if let visitType = filter.visitType, !visits.contains(where: { $0.visitType == visitType }) { return false }
        if let tag = filter.tag, !dishes.contains(where: { $0.hasTag(tag) }) { return false }
        if let dinerID = filter.dinerID, !dishes.contains(where: { $0.orderedBy?.id == dinerID }) { return false }
        if filter.wouldOrderAgainOnly,
           !RestaurantStatsCalculator.latestInstances(of: dishes).contains(where: \.wouldOrderAgain) { return false }
        return true
    }

    // MARK: Dishes

    /// One row per dish per restaurant name, so a dish eaten at several locations of a chain is a single row.
    private static func dishResults(_ restaurants: [RestaurantSnapshot], filter: HistoryFilter) -> [HistoryResult] {
        let dishes = restaurants.flatMap(\.dishes)
        return Dictionary(grouping: dishes) { "\($0.restaurantName.matchingKey)|\($0.matchingKey)" }
            .values.compactMap { instances in
                dishCandidate(instances.sorted { $0.date < $1.date }, filter: filter)
            }
    }

    private static func dishCandidate(_ oldestFirst: [DishSnapshot], filter: HistoryFilter) -> HistoryResult? {
        guard let latest = oldestFirst.last, matchesSearch(oldestFirst, text: filter.searchText),
              dishMatchesAttributes(oldestFirst, latest: latest, filter: filter) else { return nil }
        let scores = switch filter.dishScore {
        case .taste: oldestFirst.map(\.tasteScore)
        case .price: oldestFirst.map(\.priceScore)
        case .quantity: oldestFirst.map(\.quantityScore)
        }
        guard let average = RestaurantStatsCalculator.average(of: scores) else { return nil }
        let areas = Set(oldestFirst.map(\.restaurantArea))
        return HistoryResult(
            id: "\(latest.restaurantName.matchingKey)|\(latest.matchingKey)", kind: .dish, name: latest.name,
            restaurantID: latest.restaurantID, restaurantName: latest.restaurantName,
            // Name the location only when every instance came from the same one.
            restaurantArea: areas.count == 1 ? latest.restaurantArea : "",
            visitCount: oldestFirst.count, lastVisited: latest.date, average: average
        )
    }

    private static func matchesSearch(_ instances: [DishSnapshot], text: String) -> Bool {
        let query = text.trimmed
        guard !query.isEmpty else { return true }
        let haystacks = instances.flatMap { [$0.restaurantName, $0.restaurantArea, $0.name] }
        return haystacks.contains { $0.localizedStandardContains(query) }
    }

    private static func dishMatchesAttributes(_ instances: [DishSnapshot], latest: DishSnapshot, filter: HistoryFilter) -> Bool {
        if let visitType = filter.visitType, !instances.contains(where: { $0.visitType == visitType }) { return false }
        if let tag = filter.tag, !instances.contains(where: { $0.hasTag(tag) }) { return false }
        if let dinerID = filter.dinerID, !instances.contains(where: { $0.orderedBy?.id == dinerID }) { return false }
        if filter.wouldOrderAgainOnly, !latest.wouldOrderAgain { return false }
        return true
    }

    // MARK: Shared

    private static func passesThresholds(_ result: HistoryResult, filter: HistoryFilter, now: Date, calendar: Calendar) -> Bool {
        guard let olderThan = filter.lastVisitedOlderThan else { return true }
        return calendar.daysBetween(result.lastVisited, and: now) >= olderThan.minimumDays
    }

    private static func sort(_ results: [HistoryResult], by sort: HistoryFilter.Sort) -> [HistoryResult] {
        results.sorted { lhs, rhs in
            switch sort {
            // No average sorts below every score.
            case .score where lhs.average != rhs.average: (lhs.average ?? -1) > (rhs.average ?? -1)
            case .recency where lhs.lastVisited != rhs.lastVisited: lhs.lastVisited > rhs.lastVisited
            case .visits where lhs.visitCount != rhs.visitCount: lhs.visitCount > rhs.visitCount
            default: lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
            }
        }
    }
}

extension DishSnapshot {
    func hasTag(_ tag: String) -> Bool {
        flags.contains { $0.tag == tag }
    }
}

extension Calendar {
    /// Whole calendar days from `start` to `end`, never negative.
    func daysBetween(_ start: Date, and end: Date) -> Int {
        max(0, dateComponents([.day], from: startOfDay(for: start), to: startOfDay(for: end)).day ?? 0)
    }
}

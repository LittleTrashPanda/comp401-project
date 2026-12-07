import Foundation

/// Everything the History tab can search, filter and sort by.
struct HistoryFilter: Sendable, Hashable {
    enum Segment: String, Sendable, CaseIterable {
        case restaurants
        case dishes
    }

    /// Which dish score the Dishes list averages. Restaurants always average every dish's overall score.
    enum DishScore: String, Sendable, CaseIterable {
        case taste
        case price
        case quantity
    }

    enum LastVisited: String, Sendable, CaseIterable {
        case oneWeek
        case threeWeeks
        case threeMonths

        var minimumDays: Int {
            switch self {
            case .oneWeek: 7
            case .threeWeeks: 21
            case .threeMonths: 90
            }
        }
    }

    enum Sort: String, Sendable, CaseIterable {
        case score
        case recency
        case visits
    }

    var segment = Segment.restaurants
    var searchText = ""
    var dishScore = DishScore.taste
    var lastVisitedOlderThan: LastVisited?
    var visitType: VisitType?
    var tag: String?
    var dinerID: UUID?
    var wouldOrderAgainOnly = false
    var sort = Sort.score
}

/// One ranked row in History: a restaurant location, or a dish at one restaurant location.
struct HistoryResult: Identifiable, Sendable, Hashable {
    enum Kind: Sendable, Hashable {
        case restaurant
        case dish
    }

    let id: String
    let kind: Kind
    let name: String
    let restaurantID: UUID
    let restaurantName: String
    /// The restaurant's optional area or address; empty when none was given.
    let restaurantArea: String
    let visitCount: Int
    let lastVisited: Date
    /// Nil for a restaurant whose visits have no dishes left (every dish entry was deleted).
    let average: Double?
}

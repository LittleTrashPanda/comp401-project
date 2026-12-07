import Foundation

/// An editable visit before it is saved.
struct VisitDraft: Sendable, Equatable {
    var restaurantName = ""
    var restaurantArea = ""
    /// Only used when the visit creates a new restaurant.
    var restaurantLocation: RestaurantLocation?
    var date = Date.now
    var visitType = VisitType.dineIn
    var note = ""
    var dishes: [DishDraft] = []

    var hasRestaurant: Bool {
        !restaurantName.trimmed.isEmpty
    }

    var hasCompleteDishes: Bool {
        !dishes.isEmpty && dishes.allSatisfy(\.isComplete)
    }

    var isComplete: Bool {
        hasRestaurant && hasCompleteDishes
    }
}

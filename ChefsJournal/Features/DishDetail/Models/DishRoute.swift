import Foundation

/// Navigation value that opens a dish's page: every instance of `dishName` at every location
/// of the restaurant called `restaurantName`.
struct DishRoute: Hashable {
    let restaurantName: String
    let dishName: String
}

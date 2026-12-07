import Foundation

/// Navigation value that opens a restaurant's page on one of its visits.
struct RestaurantRoute: Hashable {
    let id: UUID
    /// The visit to show first, e.g. the Journal row that was tapped. Nil opens the latest visit.
    var visitID: UUID?
}

import Foundation
import SwiftData

@Model
final class Restaurant {
    var id: UUID = UUID()
    var name: String = ""
    var area: String = ""
    var createdAt: Date = Date.now
    /// The user-pinned location, if any. Both are set together.
    var latitude: Double?
    var longitude: Double?
    /// The town the pin is in, from reverse geocoding.
    var town: String = ""

    @Relationship(deleteRule: .cascade, inverse: \Visit.restaurant)
    var visits: [Visit]? = []

    init(name: String, area: String = "", createdAt: Date = .now) {
        self.name = name
        self.area = area
        self.createdAt = createdAt
    }

    var location: RestaurantLocation? {
        get {
            guard let latitude, let longitude else { return nil }
            return RestaurantLocation(coordinate: Coordinate(latitude: latitude, longitude: longitude), town: town)
        }
        set {
            latitude = newValue?.coordinate.latitude
            longitude = newValue?.coordinate.longitude
            town = newValue?.town ?? ""
        }
    }

    var lastVisitDate: Date? {
        (visits ?? []).map(\.date).max()
    }
}

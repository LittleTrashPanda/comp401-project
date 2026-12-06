import CoreLocation
import Foundation

/// A latitude/longitude pair that is Sendable and Equatable, unlike `CLLocationCoordinate2D`.
struct Coordinate: Sendable, Hashable {
    let latitude: Double
    let longitude: Double
}

extension Coordinate {
    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var locationCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }
}

/// Where a restaurant is, as pinned by the user, and the town that pin falls in.
struct RestaurantLocation: Sendable, Hashable {
    let coordinate: Coordinate
    /// Empty when the town couldn't be looked up.
    let town: String
}

extension RestaurantLocation {
    /// The town, or a stand-in when the pin's town couldn't be looked up.
    var displayName: String {
        town.isEmpty ? String(localized: "Pinned on the map") : town
    }
}

import Foundation

/// Whether the map is placing a first pin or moving an existing one.
enum LocationPickerMode: Hashable {
    /// Starts at the user's current location.
    case add
    /// Starts at the existing pin.
    case change(RestaurantLocation)
}

/// The full-screen map a restaurant's Location section opens.
enum RestaurantMapScreen: Identifiable, Hashable {
    case picker(LocationPickerMode)
    case directions(RestaurantLocation)

    var id: Self { self }
}

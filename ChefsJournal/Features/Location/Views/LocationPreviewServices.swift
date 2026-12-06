import MapKit

/// Fixed answers for the location previews, so they don't depend on the simulator's location or the network.
@MainActor
struct PreviewLocationProvider: CurrentLocationProviding {
    static let sampleLocation = RestaurantLocation(coordinate: Coordinate(latitude: 37.3349, longitude: -122.0090),
                                                   town: "Cupertino")
    private static let nearby = Coordinate(latitude: 37.3318, longitude: -122.0312)

    var error: LocationError?

    func currentCoordinate() async throws -> Coordinate {
        if let error { throw error }
        return Self.nearby
    }
}

@MainActor
struct PreviewTownGeocoder: TownGeocoding {
    func town(at coordinate: Coordinate) async throws -> String { "Cupertino" }
}

@MainActor
struct PreviewRouteProvider: RouteProviding {
    private static let travelTime: TimeInterval = 240
    private static let distance: CLLocationDistance = 900

    func route(from start: Coordinate, to destination: Coordinate) async throws -> RouteDetails {
        let points = [start.locationCoordinate, destination.locationCoordinate]
        return RouteDetails(polyline: MKPolyline(coordinates: points, count: points.count),
                            expectedTravelTime: Self.travelTime, distance: Self.distance)
    }
}

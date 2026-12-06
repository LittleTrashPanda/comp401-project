import CoreLocation
import Foundation
import MapKit

enum LocationError: LocalizedError, Equatable {
    case permissionDenied
    case locationUnavailable
    case routeUnavailable

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            String(localized: "Location access is off. You can turn it on in Settings › Chef's Journal › Location.")
        case .locationUnavailable:
            String(localized: "Your current location isn’t available right now.")
        case .routeUnavailable:
            String(localized: "Directions to this restaurant aren’t available.")
        }
    }
}

/// A driving route, as values the map can draw.
struct RouteDetails {
    let polyline: MKPolyline
    let expectedTravelTime: TimeInterval
    let distance: CLLocationDistance
}

@MainActor
protocol CurrentLocationProviding {
    /// Asks for when-in-use permission if needed and returns the first location fix.
    func currentCoordinate() async throws -> Coordinate
}

@MainActor
protocol TownGeocoding {
    /// The town or city containing the coordinate; empty when there isn't one.
    func town(at coordinate: Coordinate) async throws -> String
}

@MainActor
protocol RouteProviding {
    func route(from start: Coordinate, to destination: Coordinate) async throws -> RouteDetails
}

/// Reads the device location with CoreLocation's async live updates.
@MainActor
struct CoreLocationProvider: CurrentLocationProviding {
    func currentCoordinate() async throws -> Coordinate {
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }
        for try await update in CLLocationUpdate.liveUpdates() {
            try Task.checkCancellation()
            if update.authorizationDenied || update.authorizationDeniedGlobally {
                throw LocationError.permissionDenied
            }
            if let location = update.location {
                return Coordinate(location.coordinate)
            }
            if update.locationUnavailable {
                throw LocationError.locationUnavailable
            }
        }
        throw LocationError.locationUnavailable
    }
}

/// Looks up the town for a pin with MapKit reverse geocoding.
@MainActor
struct MapKitTownGeocoder: TownGeocoding {
    func town(at coordinate: Coordinate) async throws -> String {
        guard let request = MKReverseGeocodingRequest(location: coordinate.location) else { return "" }
        let mapItems = try await request.mapItems
        return mapItems.first?.addressRepresentations?.cityName ?? ""
    }
}

/// Calculates a driving route with MapKit.
@MainActor
struct MapKitRouteProvider: RouteProviding {
    func route(from start: Coordinate, to destination: Coordinate) async throws -> RouteDetails {
        let request = MKDirections.Request()
        request.source = MKMapItem(location: start.location, address: nil)
        request.destination = MKMapItem(location: destination.location, address: nil)
        request.transportType = .automobile
        let response = try await MKDirections(request: request).calculate()
        guard let route = response.routes.first else { throw LocationError.routeUnavailable }
        return RouteDetails(polyline: route.polyline, expectedTravelTime: route.expectedTravelTime, distance: route.distance)
    }
}

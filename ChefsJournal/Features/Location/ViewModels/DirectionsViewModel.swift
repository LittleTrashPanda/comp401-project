import Combine
import Foundation
import os

/// Loads a route from the user's current location to a restaurant's pin.
@MainActor
final class DirectionsViewModel: ObservableObject {
    @Published private(set) var route: RouteDetails?
    @Published private(set) var currentCoordinate: Coordinate?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    let destination: RestaurantLocation
    private let locationProvider: any CurrentLocationProviding
    private let routeProvider: any RouteProviding

    init(destination: RestaurantLocation,
         locationProvider: any CurrentLocationProviding = CoreLocationProvider(),
         routeProvider: any RouteProviding = MapKitRouteProvider()) {
        self.destination = destination
        self.locationProvider = locationProvider
        self.routeProvider = routeProvider
    }

    func loadRoute() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let start = try await locationProvider.currentCoordinate()
            currentCoordinate = start
            route = try await routeProvider.route(from: start, to: destination.coordinate)
        } catch {
            Logger.location.error("Directions failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = (error as? LocationError ?? .routeUnavailable).errorDescription
        }
    }

    var summary: String? {
        guard let route else { return nil }
        let time = Duration.seconds(route.expectedTravelTime).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
        let distance = Measurement(value: route.distance, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
        return String(localized: "\(time) · \(distance) by car")
    }
}

import Combine
import Foundation
import os

/// Drives the pick-a-location map. The pin is always the map's centre, so moving the map moves the pin.
@MainActor
final class LocationPickerViewModel: ObservableObject {
    /// Where the camera starts: the current location when adding, the existing pin when changing.
    @Published private(set) var startingCenter: Coordinate?
    /// The coordinate under the fixed centre pin.
    @Published private(set) var pinCoordinate: Coordinate?
    @Published private(set) var isConfirming = false
    @Published var errorMessage: String?

    let mode: LocationPickerMode
    private let locationProvider: any CurrentLocationProviding
    private let geocoder: any TownGeocoding

    init(mode: LocationPickerMode,
         locationProvider: any CurrentLocationProviding = CoreLocationProvider(),
         geocoder: any TownGeocoding = MapKitTownGeocoder()) {
        self.mode = mode
        self.locationProvider = locationProvider
        self.geocoder = geocoder
    }

    var canConfirm: Bool { pinCoordinate != nil && !isConfirming }

    func loadStartingCenter() async {
        switch mode {
        case let .change(existing):
            startingCenter = existing.coordinate
        case .add:
            do {
                startingCenter = try await locationProvider.currentCoordinate()
            } catch {
                Logger.location.error("Current location failed: \(error.localizedDescription, privacy: .public)")
                errorMessage = (error as? LocationError ?? .locationUnavailable).errorDescription
            }
        }
        pinCoordinate = startingCenter
    }

    func mapCenterChanged(to center: Coordinate) {
        pinCoordinate = center
    }

    /// Looks up the pin's town and returns the location to save. A failed lookup keeps the pin with no town.
    func confirm() async -> RestaurantLocation? {
        guard let pinCoordinate else { return nil }
        isConfirming = true
        defer { isConfirming = false }
        do {
            let town = try await geocoder.town(at: pinCoordinate)
            return RestaurantLocation(coordinate: pinCoordinate, town: town)
        } catch {
            Logger.location.error("Town lookup failed: \(error.localizedDescription, privacy: .public)")
            return RestaurantLocation(coordinate: pinCoordinate, town: "")
        }
    }
}

import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct LocationPickerViewModelTests {
    private let current = Coordinate(latitude: 51.5, longitude: -0.12)
    private let existing = RestaurantLocation(coordinate: Coordinate(latitude: 40.7, longitude: -74.0), town: "New York")

    @Test func addingStartsAtCurrentLocation() async {
        let provider = MockLocationProvider(result: .success(current))
        let viewModel = LocationPickerViewModel(mode: .add, locationProvider: provider, geocoder: MockTownGeocoder())

        await viewModel.loadStartingCenter()

        #expect(viewModel.startingCenter == current)
        #expect(viewModel.pinCoordinate == current)
        #expect(provider.requestCount == 1)
    }

    @Test func changingStartsAtExistingPinWithoutAskingForLocation() async {
        let provider = MockLocationProvider()
        let viewModel = LocationPickerViewModel(mode: .change(existing), locationProvider: provider, geocoder: MockTownGeocoder())

        await viewModel.loadStartingCenter()

        #expect(viewModel.startingCenter == existing.coordinate)
        #expect(viewModel.pinCoordinate == existing.coordinate)
        #expect(provider.requestCount == 0)
    }

    @Test func deniedLocationExplainsAndLeavesPinUnset() async {
        let provider = MockLocationProvider(result: .failure(LocationError.permissionDenied))
        let viewModel = LocationPickerViewModel(mode: .add, locationProvider: provider, geocoder: MockTownGeocoder())

        await viewModel.loadStartingCenter()

        #expect(viewModel.startingCenter == nil)
        #expect(viewModel.errorMessage == LocationError.permissionDenied.errorDescription)
        #expect(!viewModel.canConfirm)
    }

    @Test func confirmUsesMapCenterAndItsTown() async throws {
        let geocoder = MockTownGeocoder()
        let viewModel = LocationPickerViewModel(mode: .add, locationProvider: MockLocationProvider(result: .success(current)), geocoder: geocoder)
        await viewModel.loadStartingCenter()
        let moved = Coordinate(latitude: 51.6, longitude: -0.2)
        viewModel.mapCenterChanged(to: moved)

        let location = try #require(await viewModel.confirm())

        #expect(location.coordinate == moved)
        #expect(location.town == "Springfield")
        #expect(geocoder.requestedCoordinates == [moved])
    }

    @Test func confirmKeepsPinWhenTownLookupFails() async throws {
        let geocoder = MockTownGeocoder()
        geocoder.result = .failure(MockServiceError())
        let viewModel = LocationPickerViewModel(mode: .change(existing), locationProvider: MockLocationProvider(), geocoder: geocoder)
        await viewModel.loadStartingCenter()

        let location = try #require(await viewModel.confirm())

        #expect(location.coordinate == existing.coordinate)
        #expect(location.town.isEmpty)
    }
}

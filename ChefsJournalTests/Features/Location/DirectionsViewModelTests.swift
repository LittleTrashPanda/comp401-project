import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct DirectionsViewModelTests {
    private let destination = RestaurantLocation(coordinate: Coordinate(latitude: 40.7, longitude: -74.0), town: "New York")
    private let current = Coordinate(latitude: 40.6, longitude: -73.9)

    @Test func routeStartsAtCurrentLocationAndEndsAtPin() async {
        let routes = MockRouteProvider()
        let viewModel = DirectionsViewModel(destination: destination,
                                            locationProvider: MockLocationProvider(result: .success(current)),
                                            routeProvider: routes)

        await viewModel.loadRoute()

        #expect(routes.requests.count == 1)
        #expect(routes.requests.first?.from == current)
        #expect(routes.requests.first?.to == destination.coordinate)
        #expect(viewModel.route != nil)
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.currentCoordinate == current)
    }

    @Test func deniedLocationShowsMessageWithoutRoute() async {
        let routes = MockRouteProvider()
        let viewModel = DirectionsViewModel(destination: destination,
                                            locationProvider: MockLocationProvider(result: .failure(LocationError.permissionDenied)),
                                            routeProvider: routes)

        await viewModel.loadRoute()

        #expect(routes.requests.isEmpty)
        #expect(viewModel.route == nil)
        #expect(viewModel.errorMessage == LocationError.permissionDenied.errorDescription)
    }

    @Test func routeFailureShowsMessage() async {
        let routes = MockRouteProvider()
        routes.error = LocationError.routeUnavailable
        let viewModel = DirectionsViewModel(destination: destination,
                                            locationProvider: MockLocationProvider(result: .success(current)),
                                            routeProvider: routes)

        await viewModel.loadRoute()

        #expect(viewModel.route == nil)
        #expect(viewModel.errorMessage == LocationError.routeUnavailable.errorDescription)
    }
}

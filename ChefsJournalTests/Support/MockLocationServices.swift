import Foundation
import MapKit
@testable import ChefsJournal

@MainActor
final class MockLocationProvider: CurrentLocationProviding {
    var result: Result<Coordinate, Error>
    private(set) var requestCount = 0

    init(result: Result<Coordinate, Error> = .success(Coordinate(latitude: 51.5, longitude: -0.12))) {
        self.result = result
    }

    func currentCoordinate() async throws -> Coordinate {
        requestCount += 1
        return try result.get()
    }
}

@MainActor
final class MockTownGeocoder: TownGeocoding {
    var result: Result<String, Error> = .success("Springfield")
    private(set) var requestedCoordinates: [Coordinate] = []

    func town(at coordinate: Coordinate) async throws -> String {
        requestedCoordinates.append(coordinate)
        return try result.get()
    }
}

@MainActor
final class MockRouteProvider: RouteProviding {
    var error: Error?
    private(set) var requests: [(from: Coordinate, to: Coordinate)] = []

    func route(from start: Coordinate, to destination: Coordinate) async throws -> RouteDetails {
        requests.append((start, destination))
        if let error { throw error }
        var points = [start.locationCoordinate, destination.locationCoordinate]
        return RouteDetails(polyline: MKPolyline(coordinates: &points, count: points.count),
                            expectedTravelTime: 600, distance: 4_300)
    }
}

struct MockServiceError: Error {}

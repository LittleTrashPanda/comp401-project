import MapKit
import SwiftUI

/// Full-screen driving directions from the user's current location to the restaurant's pin.
struct DirectionsMapView: View {
    let restaurantName: String

    @StateObject private var viewModel: DirectionsViewModel
    @State private var cameraPosition: MapCameraPosition = .automatic
    @Environment(\.dismiss) private var dismiss

    init(restaurantName: String, destination: RestaurantLocation,
         locationProvider: any CurrentLocationProviding = CoreLocationProvider(),
         routeProvider: any RouteProviding = MapKitRouteProvider()) {
        self.restaurantName = restaurantName
        _viewModel = StateObject(wrappedValue: DirectionsViewModel(destination: destination,
                                                                   locationProvider: locationProvider,
                                                                   routeProvider: routeProvider))
    }

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition) {
                UserAnnotation()
                Marker(restaurantName, systemImage: "fork.knife", coordinate: viewModel.destination.coordinate.locationCoordinate)
                    .tint(.journalTerracotta)
                if let route = viewModel.route {
                    MapPolyline(route.polyline)
                        .stroke(.journalUmber, lineWidth: MapStyle.routeLineWidth)
                }
            }
            // MapKit's own controls are glass; the journal draws an opaque one instead.
            .mapControlVisibility(.hidden)
            .overlay(alignment: .topTrailing) { MapRecenterButton(cameraPosition: $cameraPosition) }
            .safeAreaInset(edge: .bottom) { RouteSummaryBar(viewModel: viewModel) }
            .navigationTitle(restaurantName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Return", systemImage: "chevron.left") { dismiss() }
                        .labelStyle(.titleAndIcon)
                        .accessibilityIdentifier("returnFromDirectionsButton")
                }
                .journalToolbarItem()
            }
        }
        .task {
            cameraPosition = .region(viewModel.destination.coordinate.region)
            await viewModel.loadRoute()
            // Frame the start, the pin and the line between them once the route is known.
            if viewModel.route != nil { cameraPosition = .automatic }
        }
    }
}

/// Travel time and distance, a loading line, or why there's no route.
private struct RouteSummaryBar: View {
    @ObservedObject var viewModel: DirectionsViewModel

    var body: some View {
        Group {
            if let summary = viewModel.summary {
                Label(summary, systemImage: "car.fill")
            } else if let errorMessage = viewModel.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
            } else if viewModel.isLoading {
                Label("Finding a route…", systemImage: "location")
            }
        }
        .font(.body)
        .foregroundStyle(.journalInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .background(.journalSurface)
        .overlay(alignment: .top) { Rectangle().fill(.journalRule).frame(height: Sizing.hairline) }
    }
}

#Preview("Route") {
    DirectionsMapView(restaurantName: "Bella Italia", destination: PreviewLocationProvider.sampleLocation,
                      locationProvider: PreviewLocationProvider(), routeProvider: PreviewRouteProvider())
}

#Preview("Location denied") {
    DirectionsMapView(restaurantName: "Bella Italia", destination: PreviewLocationProvider.sampleLocation,
                      locationProvider: PreviewLocationProvider(error: .permissionDenied),
                      routeProvider: PreviewRouteProvider())
}

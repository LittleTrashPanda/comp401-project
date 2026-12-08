import MapKit
import SwiftUI

/// Full-screen map for choosing a restaurant's location. The pin is fixed to the centre, so the user
/// moves the map under it; there's no way to drop extra pins.
struct LocationPickerView: View {
    let onConfirm: (RestaurantLocation) -> Void

    @StateObject private var viewModel: LocationPickerViewModel
    @State private var cameraPosition: MapCameraPosition = .automatic
    @Environment(\.dismiss) private var dismiss

    init(mode: LocationPickerMode,
         locationProvider: any CurrentLocationProviding = CoreLocationProvider(),
         geocoder: any TownGeocoding = MapKitTownGeocoder(),
         onConfirm: @escaping (RestaurantLocation) -> Void) {
        self.onConfirm = onConfirm
        _viewModel = StateObject(wrappedValue: LocationPickerViewModel(mode: mode, locationProvider: locationProvider,
                                                                       geocoder: geocoder))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(viewModel.mode == .add ? "Add Location" : "Change Location")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbarContent }
        }
        .task {
            await viewModel.loadStartingCenter()
            guard let center = viewModel.startingCenter else { return }
            cameraPosition = .region(center.region)
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.startingCenter != nil {
            map
        } else if let errorMessage = viewModel.errorMessage {
            ContentUnavailableView("Location Unavailable", systemImage: "location.slash",
                                   description: Text(errorMessage))
        } else {
            ProgressView("Finding your location…")
        }
    }

    private var map: some View {
        Map(position: $cameraPosition) {
            UserAnnotation()
        }
        // MapKit's own controls are glass; the journal draws an opaque one instead.
        .mapControlVisibility(.hidden)
        .overlay(alignment: .topTrailing) { MapRecenterButton(cameraPosition: $cameraPosition) }
        .onMapCameraChange(frequency: .onEnd) { context in
            viewModel.mapCenterChanged(to: Coordinate(context.region.center))
        }
        .overlay { CenterPinView() }
        .ignoresSafeArea(edges: .bottom)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        .journalToolbarItem()
        ToolbarItem(placement: .confirmationAction) {
            Button("Confirm") {
                Task {
                    guard let location = await viewModel.confirm() else { return }
                    onConfirm(location)
                    dismiss()
                }
            }
            .disabled(!viewModel.canConfirm)
            .accessibilityIdentifier("confirmLocationButton")
        }
        .journalToolbarItem()
    }
}

/// The pin drawn over the map's centre; its point, not its middle, marks the spot.
private struct CenterPinView: View {
    var body: some View {
        Image(systemName: "mappin")
            .resizable()
            .scaledToFit()
            .frame(height: MapStyle.centerPinSize)
            .foregroundStyle(.journalTerracotta)
            .offset(y: -MapStyle.centerPinSize / 2)
            .allowsHitTesting(false)
            .accessibilityLabel("Restaurant pin, at the centre of the map")
    }
}

extension Coordinate {
    /// A region of the standard location-map size centred here.
    var region: MKCoordinateRegion {
        MKCoordinateRegion(center: locationCoordinate, latitudinalMeters: MapStyle.regionSpan,
                           longitudinalMeters: MapStyle.regionSpan)
    }
}

#Preview("Add") {
    LocationPickerView(mode: .add, locationProvider: PreviewLocationProvider(), geocoder: PreviewTownGeocoder()) { _ in }
}

#Preview("Change") {
    LocationPickerView(mode: .change(PreviewLocationProvider.sampleLocation), locationProvider: PreviewLocationProvider(),
                       geocoder: PreviewTownGeocoder()) { _ in }
}

#Preview("Location denied") {
    LocationPickerView(mode: .add, locationProvider: PreviewLocationProvider(error: .permissionDenied),
                       geocoder: PreviewTownGeocoder()) { _ in }
}

import MapKit
import SwiftUI

/// An opaque "show my location" button for the location maps, in place of MapKit's glass controls.
struct MapRecenterButton: View {
    @Binding var cameraPosition: MapCameraPosition

    var body: some View {
        Button("Show my location", systemImage: "location") {
            withAnimation(Timing.controlChange) { cameraPosition = .userLocation(fallback: cameraPosition) }
        }
        .labelStyle(.iconOnly)
        .font(.title3)
        .foregroundStyle(.journalUmber)
        .frame(width: Sizing.minimumTapTarget, height: Sizing.minimumTapTarget)
        .background(.journalSurface, in: .circle)
        .overlay(Circle().strokeBorder(.journalRule, lineWidth: Sizing.hairline))
        .buttonStyle(JournalPressButtonStyle())
        .padding(Spacing.m)
    }
}

#Preview("Recenter button") {
    @Previewable @State var position = MapCameraPosition.automatic
    MapRecenterButton(cameraPosition: $position)
        .background(.journalPaper)
}

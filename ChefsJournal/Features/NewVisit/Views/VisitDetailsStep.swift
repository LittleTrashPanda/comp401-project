import SwiftUI

/// Step 2: area (new restaurants only), date, visit type, experience score and note.
struct VisitDetailsStep: View {
    @ObservedObject var viewModel: NewVisitViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.section) {
            Text(viewModel.draft.restaurantName)
                .font(.journalRowName)
                .foregroundStyle(.journalCobalt)
            if !viewModel.headsUpLines.isEmpty {
                HeadsUpBannerView(lines: viewModel.headsUpLines)
            }
            if viewModel.isNewRestaurant {
                JournalTextField(title: "Area or address (optional)", text: $viewModel.draft.restaurantArea)
                RestaurantLocationButton(location: viewModel.draft.restaurantLocation) {
                    viewModel.isPickingLocation = true
                }
            }
            DatePicker("Date", selection: $viewModel.draft.date, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.compact)
            Picker("Visit type", selection: $viewModel.draft.visitType) {
                ForEach(VisitType.allCases, id: \.self) { type in
                    Text(type.title).tag(type)
                }
            }
            .pickerStyle(.segmented)
            ScoreSliderView(title: "Restaurant experience", score: $viewModel.draft.experienceScore,
                            tint: .journalTomato, accessibilityIdentifier: "experienceSlider")
            JournalTextField(title: "What should future you remember?", text: $viewModel.draft.note, isMultiline: true)
        }
    }
}

/// "Add location" before a pin is chosen; afterwards the pin's town with "Change location".
struct RestaurantLocationButton: View {
    let location: RestaurantLocation?
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if let location {
                Label(location.displayName, systemImage: "mappin.and.ellipse")
                    .font(.body)
                    .foregroundStyle(.journalInk)
            }
            Button(location == nil ? "Add location" : "Change location",
                   systemImage: location == nil ? "mappin.circle" : "arrow.triangle.swap", action: action)
                .buttonStyle(OutlineButtonStyle())
                .accessibilityIdentifier("restaurantLocationButton")
        }
    }
}

/// A labelled text field on the surface colour, used across the forms.
struct JournalTextField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    var isMultiline = false
    var accessibilityIdentifier = ""

    private static let multilineRange = 3...6

    var body: some View {
        Group {
            if isMultiline {
                TextField(title, text: $text, axis: .vertical)
                    .lineLimit(Self.multilineRange)
            } else {
                TextField(title, text: $text)
            }
        }
        .accessibilityIdentifier(accessibilityIdentifier)
        .padding(Spacing.s)
        .frame(minHeight: Sizing.minimumTapTarget)
        .background(.journalSurface, in: .rect(cornerRadius: Radius.small))
        .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(.journalRule, lineWidth: Sizing.hairline))
    }
}

#Preview("New restaurant, no location") {
    let container = PreviewData.makeContainer()
    let viewModel = NewVisitViewModel(store: JournalStore(modelContext: container.mainContext))
    viewModel.searchQuery = "Corner Bistro"
    viewModel.addNewRestaurant()
    return ScrollView { VisitDetailsStep(viewModel: viewModel).padding() }
}

#Preview("New restaurant, pinned") {
    let container = PreviewData.makeContainer()
    let viewModel = NewVisitViewModel(store: JournalStore(modelContext: container.mainContext))
    viewModel.searchQuery = "Corner Bistro"
    viewModel.addNewRestaurant()
    viewModel.setRestaurantLocation(PreviewLocationProvider.sampleLocation)
    return ScrollView { VisitDetailsStep(viewModel: viewModel).padding() }
}

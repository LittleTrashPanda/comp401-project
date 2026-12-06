import SwiftUI

/// Area eyebrow, serif name and the summary strip.
struct RestaurantHeaderView: View {
    let display: RestaurantDetailDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            if !display.area.isEmpty {
                Text(display.area)
                    .font(.journalEyebrow)
                    .textCase(.uppercase)
                    .tracking(Typography.eyebrowTracking)
                    .foregroundStyle(.journalMuted)
            }
            Text(display.name)
                .font(.journalTitle)
                .foregroundStyle(.journalInk)
                .accessibilityAddTraits(.isHeader)
            SummaryStripView(columns: [
                .init(value: display.visitCountText, caption: "Visits"),
                .init(value: display.averageExperienceText, caption: "Avg. experience"),
                .init(value: display.lastVisitedText, caption: "Last visited"),
            ])
        }
        .padding(.top, Spacing.m)
    }
}

/// Experience chart with ≥ 2 visits and a trend badge with ≥ 3; otherwise the latest stamp.
struct ExperienceHistorySection: View {
    let display: RestaurantDetailDisplay

    private static let minimumChartPoints = 2

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("Experience history")
                    .font(.headline)
                Spacer()
                if let trend = display.trend {
                    TrendBadgeView(trend: trend)
                }
            }
            if display.experiencePoints.count >= Self.minimumChartPoints {
                ScoreChartView(series: [.init(name: "Experience", points: display.experiencePoints, color: .journalTomato)])
            } else {
                HStack(spacing: Spacing.m) {
                    if let latestExperience = display.latestExperience {
                        ExperienceStampView(score: latestExperience)
                    }
                    Text("Not enough visits yet")
                        .font(.callout)
                        .foregroundStyle(.journalMuted)
                }
            }
        }
    }
}

/// "Dishes — Best first": the latest instance of each dish.
struct RestaurantDishesSection: View {
    let restaurantName: String
    let dishes: [RestaurantDishRow]
    let chips: [DishFilterChip]
    @Binding var selection: RestaurantDishFilter

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "Dishes", detail: "Best first")
            if chips.count > 1 {
                ScrollView(.horizontal) {
                    HStack(spacing: Spacing.xs) {
                        ForEach(chips) { chip in
                            ChipView(chip.title, kind: .selectable(isSelected: chip.filter == selection) { selection = chip.filter })
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .padding(.bottom, Spacing.xs)
            }
            if dishes.isEmpty {
                Text("No dishes match this filter.")
                    .font(.callout)
                    .foregroundStyle(.journalMuted)
                    .padding(.vertical, Spacing.s)
            }
            ForEach(dishes) { dish in
                NavigationLink(value: DishRoute(restaurantName: restaurantName, dishName: dish.name)) {
                    RestaurantDishRowView(dish: dish)
                }
                .buttonStyle(.plain)
                Divider().overlay(.journalRule)
            }
        }
    }
}

private struct RestaurantDishRowView: View {
    let dish: RestaurantDishRow

    var body: some View {
        HStack(spacing: Spacing.s) {
            PhotoThumbnailView(photoData: dish.photoData, placeholderText: String(dish.name.prefix(1)),
                               shape: .arched, side: Sizing.dishRowPhoto)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(dish.name)
                    .font(.journalRowName)
                    .foregroundStyle(.journalInk)
                if dish.wouldOrderAgain {
                    Label("Would order again", systemImage: "checkmark")
                        .font(.caption)
                        .foregroundStyle(.journalSuccess)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            DishScoresView(taste: dish.tasteScore, price: dish.priceScore, quantity: dish.quantityScore)
        }
        .padding(.vertical, Spacing.s)
        .contentShape(.rect)
    }
}

/// Every visit, newest first. Tapping a visit offers edit or delete.
struct RestaurantVisitsSection: View {
    let rows: [RestaurantVisitRow]
    let onSelect: (RestaurantVisitRow) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "Visits", detail: "Tap to edit or delete")
            ForEach(rows) { row in
                Button { onSelect(row) } label: {
                    RestaurantVisitRowView(row: row)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("visitRow")
                Divider().overlay(.journalRule)
            }
        }
    }
}

private struct RestaurantVisitRowView: View {
    let row: RestaurantVisitRow

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            ExperienceStampView(score: row.experienceScore, size: .compact)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("\(row.date.formatted(date: .abbreviated, time: .omitted)) · \(row.visitTypeText)")
                    .font(.caption)
                    .foregroundStyle(.journalMuted)
                if !row.dishNames.isEmpty {
                    Text(row.dishNames)
                        .font(.callout)
                        .foregroundStyle(.journalInk)
                }
                if !row.note.isEmpty {
                    Text("“\(row.note)”")
                        .font(.system(.callout, design: .serif).italic())
                        .foregroundStyle(.journalMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Spacing.s)
        .contentShape(.rect)
    }
}

/// Where the restaurant is: directions and change when it's pinned, otherwise a way to add a pin.
struct RestaurantLocationSection: View {
    let location: RestaurantLocation?
    let onDirections: (RestaurantLocation) -> Void
    let onPick: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeading(title: "Location")
            if let location {
                Label(location.displayName, systemImage: "mappin.and.ellipse")
                    .font(.body)
                    .foregroundStyle(.journalInk)
                ViewThatFits {
                    HStack(spacing: Spacing.s) { buttons(for: location) }
                    VStack(alignment: .leading, spacing: Spacing.s) { buttons(for: location) }
                }
            } else {
                Button("Add location", systemImage: "mappin.circle", action: onPick)
                    .buttonStyle(OutlineButtonStyle())
                    .accessibilityIdentifier("addLocationButton")
            }
        }
    }

    @ViewBuilder
    private func buttons(for location: RestaurantLocation) -> some View {
        Button("Directions", systemImage: "car.fill") { onDirections(location) }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("directionsButton")
        Button("Change location", systemImage: "arrow.triangle.swap", action: onPick)
            .buttonStyle(OutlineButtonStyle())
            .accessibilityIdentifier("changeLocationButton")
    }
}

/// Bold heading with a muted detail on the right, e.g. "Dishes — Best first".
struct SectionHeading: View {
    let title: LocalizedStringKey
    var detail: LocalizedStringKey?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.journalMuted)
            }
        }
        .padding(.bottom, Spacing.xs)
    }
}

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
                .init(value: display.averageDishScoreText, caption: "Avg. dish score"),
                .init(value: display.lastVisitedText, caption: "Last visited"),
            ])
        }
        .padding(.top, Spacing.m)
    }
}

/// The dishes from the visit being viewed, best first, headed with that visit's date.
struct RestaurantDishesSection: View {
    let restaurantName: String
    let visitDateText: String
    let visitHasNoDishes: Bool
    let dishes: [RestaurantDishRow]
    let chips: [DishFilterChip]
    @Binding var selection: RestaurantDishFilter

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "Dishes this visit", detail: "\(visitDateText)")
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
                Text(visitHasNoDishes ? "No dishes are logged for this visit." : "No dishes match this filter.")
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

/// "Previous visits": the visit being viewed first, then the rest newest first.
/// Tapping a visit shows its dishes; each row's menu edits or deletes it.
struct RestaurantVisitsSection: View {
    let rows: [RestaurantVisitRow]
    let onSelect: (RestaurantVisitRow) -> Void
    let onEdit: (RestaurantVisitRow) -> Void
    let onDelete: (RestaurantVisitRow) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "Previous visits", detail: "Tap to view its dishes")
            ForEach(rows) { row in
                HStack(alignment: .top, spacing: Spacing.xs) {
                    Button { onSelect(row) } label: {
                        RestaurantVisitRowView(row: row)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("visitRow")
                    .accessibilityHint(Text("Shows this visit's dishes"))
                    VisitActionsMenu(onEdit: { onEdit(row) }, onDelete: { onDelete(row) })
                }
                Divider().overlay(.journalRule)
            }
        }
    }
}

private struct RestaurantVisitRowView: View {
    let row: RestaurantVisitRow

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            DishAverageStampView(averageText: row.dishAverageText)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                if row.isCurrent {
                    Text("Viewing")
                        .font(.journalEyebrow)
                        .textCase(.uppercase)
                        .tracking(Typography.eyebrowTracking)
                        .foregroundStyle(.journalCobalt)
                }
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
        .accessibilityElement(children: .combine)
    }
}

/// The "⋯" on each visit: Edit Visit and Delete Visit.
private struct VisitActionsMenu: View {
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Menu {
            Button("Edit Visit", systemImage: "pencil", action: onEdit)
            Button("Delete Visit", systemImage: "trash", role: .destructive, action: onDelete)
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.title3)
                .foregroundStyle(.journalMuted)
                .frame(width: Sizing.minimumTapTarget, height: Sizing.minimumTapTarget)
        }
        .accessibilityLabel(Text("Visit options"))
        .accessibilityIdentifier("visitOptions")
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

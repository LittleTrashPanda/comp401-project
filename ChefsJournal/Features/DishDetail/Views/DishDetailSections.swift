import SwiftUI

// MARK: - Title

/// The dish name in large serif type with its restaurant underneath.
struct DishTitleHeader: View {
    let display: DishDetailDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text(display.name)
                .font(.journalLargeTitle)
                .foregroundStyle(.journalInk)
                .accessibilityAddTraits(.isHeader)
            Text(display.restaurantName)
                .font(.journalSubtitle)
                .foregroundStyle(.journalInk)
            if !display.flagTexts.isEmpty {
                DishFlagsLine(flagTexts: display.flagTexts)
                    .padding(.top, Spacing.xxs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Spacing.section)
    }
}

/// Allergens and dietary flags in small red type, with a warning icon so colour isn't the only signal.
private struct DishFlagsLine: View {
    let flagTexts: [String]

    var body: some View {
        Label {
            Text(flagTexts.joined(separator: " · "))
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.journalTomato)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Dietary flags: \(flagTexts.formatted(.list(type: .and)))"))
        .accessibilityIdentifier("dishFlags")
    }
}

// MARK: - Gallery

/// Every photo of the dish, newest first, with arrows to step through them.
/// The caption names the location each photo was taken at.
struct DishPhotoGallery: View {
    let entries: [DishEntryDisplay]
    let photoData: (UUID) -> Data?

    @State private var selection: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            TabView(selection: $selection) {
                ForEach(entries) { entry in
                    PhotoThumbnailView(photoData: photoData(entry.id), placeholderText: "", shape: .hero,
                                       side: Sizing.heroPhotoSide)
                        .tag(Optional(entry.id))
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .aspectRatio(Sizing.heroAspectRatio, contentMode: .fit)
            .overlay { if entries.count > 1 { arrows } }
            caption
        }
        .onAppear { if selection == nil { selection = entries.first?.id } }
        .onChange(of: entries.map(\.id)) { _, ids in
            if let selection, ids.contains(selection) { return }
            selection = ids.first
        }
    }

    private var currentIndex: Int {
        entries.firstIndex { $0.id == selection } ?? 0
    }

    private var arrows: some View {
        HStack {
            GalleryArrowButton(direction: .previous, isEnabled: currentIndex > 0) { step(by: -1) }
            Spacer()
            GalleryArrowButton(direction: .next, isEnabled: currentIndex < entries.count - 1) { step(by: 1) }
        }
        .padding(.horizontal, Spacing.xs)
    }

    @ViewBuilder
    private var caption: some View {
        if entries.indices.contains(currentIndex) {
            let entry = entries[currentIndex]
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(entry.placeTitle)
                        .font(.journalEyebrow)
                        .textCase(.uppercase)
                        .tracking(Typography.eyebrowTracking)
                        .foregroundStyle(.journalMuted)
                    Text(entry.date, format: .dateTime.day().month(.wide).year())
                        .font(.footnote)
                        .foregroundStyle(.journalMuted)
                }
                Spacer()
                if entries.count > 1 {
                    Text("\(currentIndex + 1) of \(entries.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.journalMuted)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func step(by offset: Int) {
        let target = currentIndex + offset
        guard entries.indices.contains(target) else { return }
        withAnimation(.snappy) { selection = entries[target].id }
    }
}

private struct GalleryArrowButton: View {
    enum Direction {
        case previous
        case next
    }

    let direction: Direction
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: direction == .previous ? "chevron.left" : "chevron.right")
                .font(.body.weight(.semibold))
                .foregroundStyle(.journalCobalt)
                .frame(width: Sizing.minimumTapTarget, height: Sizing.minimumTapTarget)
                .background(.journalSurface, in: .circle)
                .overlay(Circle().strokeBorder(.journalRule, lineWidth: Sizing.hairline))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0)
        .accessibilityLabel(Text(direction == .previous ? "Previous photo" : "Next photo"))
    }
}

// MARK: - Entries

/// Every time the dish was ordered, newest first, separated by thin rules. Tap one for its details.
struct DishEntriesSection: View {
    let entries: [DishEntryDisplay]
    let onSelect: (DishEntryDisplay) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "Entries", detail: "Tap for details")
            Divider().overlay(.journalRule)
            ForEach(entries) { entry in
                Button { onSelect(entry) } label: {
                    DishEntryRow(entry: entry)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("dishEntryRow")
                Divider().overlay(.journalRule)
            }
        }
    }
}

private struct DishEntryRow: View {
    let entry: DishEntryDisplay

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(entry.date, format: .dateTime.day().month(.wide).year())
                        .font(.journalRowName)
                        .foregroundStyle(.journalInk)
                    Text(entry.placeTitle)
                        .font(.caption)
                        .foregroundStyle(.journalMuted)
                }
                if !entry.note.isEmpty {
                    Text(entry.note)
                        .font(.system(.subheadline, design: .serif))
                        .foregroundStyle(.journalInk)
                }
                ScoreTagsView(taste: entry.tasteScore, price: entry.priceScore, quantity: entry.quantityScore)
                OrderAgainLabel(wouldOrderAgain: entry.wouldOrderAgain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.journalMuted)
                .padding(.top, Spacing.xxs)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Spacing.m)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// A green check for "Would order again"; a quieter cross otherwise. The wording differs too, not just the colour.
struct OrderAgainLabel: View {
    let wouldOrderAgain: Bool

    var body: some View {
        Label(wouldOrderAgain ? "Would order again" : "Wouldn’t order again",
              systemImage: wouldOrderAgain ? "checkmark.circle.fill" : "xmark.circle")
            .font(.subheadline.weight(wouldOrderAgain ? .semibold : .regular))
            .foregroundStyle(wouldOrderAgain ? .journalSuccess : .journalMuted)
    }
}

/// Small "Taste 8 · Price 6 · Quantity 7" capsules, wrapping onto a second line when they don't fit.
struct ScoreTagsView: View {
    let taste: Int
    let price: Int
    let quantity: Int

    var body: some View {
        FlowLayout().callAsFunction {
            tag("Taste", score: taste)
            tag("Price", score: price)
            tag("Quantity", score: quantity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Taste \(taste), price \(price), quantity \(quantity)"))
    }

    private func tag(_ title: LocalizedStringKey, score: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xxs) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.journalMuted)
            Text(score, format: .number)
                .font(.system(.subheadline, design: .serif).weight(.semibold))
                .foregroundStyle(.journalCobalt)
        }
        .padding(.horizontal, Spacing.xs)
        .padding(.vertical, Spacing.xxs)
        .background(.journalCobaltSoft.opacity(Sizing.pressedOpacity), in: .capsule)
    }
}

// MARK: - Compare

/// The same dish at each restaurant, in a square-cornered table: each score is the last visit's,
/// with the average across every visit in small grey type below. Tap a row for that restaurant's latest entry.
struct DishCompareSection: View {
    let rows: [ComparisonRow]
    let onSelect: (ComparisonRow) -> Void

    /// Shared by the headings and the scores so each column lines up.
    @ScaledMetric(relativeTo: .title3) private var scoreColumnWidth = Sizing.minimumTapTarget

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "Compare", detail: "Last visit, average below")
            VStack(spacing: 0) {
                columnHeadings
                ForEach(rows) { row in
                    Divider().overlay(.journalRule)
                    Button { onSelect(row) } label: {
                        CompareRowView(row: row, scoreColumnWidth: scoreColumnWidth)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("compareRow")
                }
            }
            .background(.journalSurface)
            .overlay(Rectangle().strokeBorder(.journalRule, lineWidth: Sizing.hairline))
        }
    }

    private var columnHeadings: some View {
        HStack {
            Text("Restaurant")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Taste")
                .frame(width: scoreColumnWidth)
            Text("Price")
                .frame(width: scoreColumnWidth)
            // Abbreviated to fit the score column; VoiceOver reads the full word.
            Text("Qty")
                .frame(width: scoreColumnWidth)
                .accessibilityLabel("Quantity")
            chevronSpace
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.journalMuted)
        .padding(Spacing.s)
    }

    /// Keeps the headings aligned with rows that end in a chevron.
    private var chevronSpace: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .hidden()
    }
}

private struct CompareRowView: View {
    let row: ComparisonRow
    let scoreColumnWidth: CGFloat

    var body: some View {
        HStack {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Circle()
                    .fill(row.isCurrent ? Color.journalCobalt : .clear)
                    .frame(width: Spacing.xs, height: Spacing.xs)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(row.restaurantName)
                        .font(.system(.body, design: .serif).weight(row.isCurrent ? .semibold : .regular))
                    Text("Last visit \(row.date, format: .dateTime.day().month(.abbreviated).year())")
                        .font(.caption)
                        .foregroundStyle(.journalMuted)
                    if row.entryCount > 1 {
                        Text("\(row.entryCount) visits")
                            .font(.caption)
                            .foregroundStyle(.journalMuted)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            CompareScoreCell(lastVisit: row.tasteScore, average: row.averageTaste)
                .frame(width: scoreColumnWidth)
            CompareScoreCell(lastVisit: row.priceScore, average: row.averagePrice)
                .frame(width: scoreColumnWidth)
            CompareScoreCell(lastVisit: row.quantityScore, average: row.averageQuantity)
                .frame(width: scoreColumnWidth)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.journalMuted)
                .accessibilityHidden(true)
        }
        .foregroundStyle(.journalInk)
        .padding(Spacing.s)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(row.isCurrent
            ? "\(row.restaurantName), this restaurant: last visit taste \(row.tasteScore), price \(row.priceScore), quantity \(row.quantityScore)"
            : "\(row.restaurantName): last visit taste \(row.tasteScore), price \(row.priceScore), quantity \(row.quantityScore)"))
        .accessibilityValue(Text("Average taste \(ScoreFormatting.average(row.averageTaste)), price \(ScoreFormatting.average(row.averagePrice)), quantity \(ScoreFormatting.average(row.averageQuantity))"))
    }
}

/// The last visit's score, with the average across every visit small and grey underneath.
private struct CompareScoreCell: View {
    let lastVisit: Int
    let average: Double

    var body: some View {
        VStack(spacing: 0) {
            Text(lastVisit, format: .number)
                .font(.journalScore)
                .foregroundStyle(.journalInk)
            Text("avg \(ScoreFormatting.average(average))")
                .font(.caption2)
                .foregroundStyle(.journalMuted)
                .lineLimit(1)
                .fixedSize()
        }
    }
}

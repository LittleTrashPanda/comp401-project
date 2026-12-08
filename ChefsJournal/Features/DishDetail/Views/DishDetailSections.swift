import os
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

/// Every photo of the dish as small tiles in a fixed area. They start in a grid, then drift around,
/// bouncing off the area's edges and passing behind one another. "Stop animation" settles them back
/// into the grid. Tapping a photo grows it to fill the area and pauses everything until it's tapped again.
struct DishPhotoGallery: View {
    let entries: [DishEntryDisplay]
    let photoData: (UUID) -> Data?

    @State private var areaWidth: CGFloat = 0
    @State private var isFloating = true
    @State private var clock = FloatingClock()
    @State private var expandedID: UUID?
    /// Decoded once per photo: the tiles move every frame, so they mustn't reload photos as they go.
    @State private var thumbnails: [UUID: CGImage] = [:]
    @Namespace private var photoSpace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale

    private var layout: FloatingPhotoLayout {
        FloatingPhotoLayout(areaWidth: areaWidth, photoCount: entries.count, spacing: Spacing.xs,
                            minimumAspectRatio: Sizing.heroAspectRatio)
    }

    private var expandedEntry: DishEntryDisplay? {
        entries.first { $0.id == expandedID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            area
            footer
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { areaWidth = $0 }
        .task(id: entries.map(\.id)) { await loadThumbnails() }
        .onAppear(perform: startOnAppear)
        // A photo that's deleted while enlarged falls back to the tiles.
        .onChange(of: entries.map(\.id)) { _, ids in
            if let expandedID, !ids.contains(expandedID) { collapse() }
        }
    }

    private var area: some View {
        let layout = layout
        return TimelineView(.animation(paused: !clock.isRunning)) { context in
            let elapsed = clock.elapsed(at: context.date)
            ZStack(alignment: .topLeading) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    if entry.id != expandedID {
                        let origin = isFloating ? layout.floatingOrigin(of: index, elapsed: elapsed) : layout.gridOrigin(of: index)
                        tile(entry, elapsed: elapsed)
                            .frame(width: layout.tileSide, height: layout.tileSide)
                            .matchedGeometryEffect(id: entry.id, in: photoSpace)
                            .position(x: origin.x + layout.tileSide / 2, y: origin.y + layout.tileSide / 2)
                    }
                }
                if let expanded = expandedEntry {
                    expandedPhoto(expanded)
                        .frame(width: layout.areaWidth, height: layout.areaHeight)
                        .matchedGeometryEffect(id: expanded.id, in: photoSpace)
                        .position(x: layout.areaWidth / 2, y: layout.areaHeight / 2)
                        .zIndex(1)
                }
            }
            .frame(width: layout.areaWidth, height: layout.areaHeight, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: layout.areaHeight)
        // Shows the edges the photos bounce off.
        .background(.journalSurface, in: .rect(cornerRadius: Radius.small))
        .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(.journalRule, lineWidth: Sizing.hairline))
    }

    /// Each photo's ID seeds its blob, so every tile starts as a different shape and morphs on its own.
    /// The blob follows the same clock as the floating, so it rests when the animation is stopped.
    private func tile(_ entry: DishEntryDisplay, elapsed: TimeInterval) -> some View {
        let blob = BlobShape(pushes: BlobMorph(id: entry.id).pushes(at: elapsed))
        return Button { expand(entry.id) } label: {
            FloatingTileImage(image: thumbnails[entry.id])
                .equatable()
                .clipShape(blob)
                .contentShape(blob)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Photo from \(entry.placeTitle), \(entry.date.formatted(date: .abbreviated, time: .omitted))"))
        .accessibilityHint(Text("Enlarges the photo"))
        .accessibilityIdentifier("dishPhotoTile")
    }

    private func expandedPhoto(_ entry: DishEntryDisplay) -> some View {
        Button(action: collapse) {
            PhotoThumbnailView(photoData: photoData(entry.id), placeholderText: "", shape: .hero, side: Sizing.heroPhotoSide)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Photo from \(entry.placeTitle), \(entry.date.formatted(date: .abbreviated, time: .omitted))"))
        .accessibilityHint(Text("Shrinks the photo back"))
        .accessibilityIdentifier("dishPhotoExpanded")
    }

    @ViewBuilder
    private var footer: some View {
        HStack(alignment: .firstTextBaseline) {
            if let expanded = expandedEntry {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(expanded.placeTitle)
                        .font(.journalEyebrow)
                        .textCase(.uppercase)
                        .tracking(Typography.eyebrowTracking)
                        .foregroundStyle(.journalMuted)
                    Text(expanded.date, format: .dateTime.day().month(.wide).year())
                        .font(.footnote)
                        .foregroundStyle(.journalMuted)
                }
                .accessibilityElement(children: .combine)
            } else {
                Text("Tap a photo to enlarge it")
                    .font(.caption)
                    .foregroundStyle(.journalMuted)
            }
            Spacer()
            Button(isFloating ? "Stop animation" : "Start animation",
                   systemImage: isFloating ? "pause.circle" : "play.circle", action: toggleFloating)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.journalCobalt)
                .accessibilityIdentifier("photoAnimationToggle")
        }
    }

    // MARK: Actions

    /// Floating starts straight away, unless Reduce Motion is on.
    private func startOnAppear() {
        guard !reduceMotion else {
            isFloating = false
            return
        }
        if isFloating, expandedID == nil { clock.resume(at: .now) }
    }

    private func toggleFloating() {
        if isFloating {
            // Glide back into the grid, the blobs easing back to their starting shapes on the way.
            withAnimation(reduceMotion ? nil : .snappy) {
                isFloating = false
                clock.reset()
            }
        } else {
            // The grid is where floating begins, so starting again is seamless.
            isFloating = true
            clock.reset()
            if expandedID == nil { clock.resume(at: .now) }
        }
    }

    private func expand(_ id: UUID) {
        clock.pause(at: .now)
        withAnimation(reduceMotion ? nil : .snappy) { expandedID = id }
    }

    private func collapse() {
        withAnimation(reduceMotion ? nil : .snappy) { expandedID = nil }
        if isFloating { clock.resume(at: .now) }
    }

    private func loadThumbnails() async {
        for entry in entries where thumbnails[entry.id] == nil {
            guard let data = photoData(entry.id) else { continue }
            do {
                thumbnails[entry.id] = try await PhotoProcessor().thumbnail(from: data, pointSize: Sizing.galleryTile,
                                                                            scale: displayScale)
            } catch {
                Logger.photos.error("Gallery thumbnail failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}

/// A tile's already-decoded image, so moving tiles never decode photos. The gallery clips it to its blob. Equatable by image identity
/// so a tile only redraws when its picture changes, not on every frame of the animation.
private struct FloatingTileImage: View, @MainActor Equatable {
    let image: CGImage?

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: displayScale)
                    .resizable()
                    .scaledToFill()
            } else {
                Rectangle().fill(.journalCobaltSoft)
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
    }

    static func == (lhs: FloatingTileImage, rhs: FloatingTileImage) -> Bool {
        lhs.image === rhs.image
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

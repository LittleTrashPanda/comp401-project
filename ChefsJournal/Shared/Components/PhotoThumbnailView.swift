import os
import SwiftUI

/// A dish photo cropped to a circle, square, arch or hero shape, or an initials placeholder when there's no photo.
struct PhotoThumbnailView: View {
    enum Shape {
        case circle
        /// Softly rounded corners, so a photo reads as food rather than a profile picture.
        case square
        case arched
        /// Fills the proposed size with softly rounded corners, for grids; `side` only sets the decode size.
        case tile
        /// Fills the proposed width; `side` only sets the decode size.
        case hero
    }

    let photoData: Data?
    let placeholderText: String
    var shape: Shape = .circle
    var side: CGFloat = Sizing.visitRowPhoto

    @Environment(\.displayScale) private var displayScale
    @State private var thumbnail: CGImage?

    var body: some View {
        content
            .frame(width: fillsProposedSize ? nil : side, height: fillsProposedSize ? nil : side)
            // A filled photo is wider or taller than its space; sizing to the space lets the clip crop the excess.
            .frame(minWidth: fillsProposedSize ? 0 : nil, maxWidth: fillsProposedSize ? .infinity : nil,
                   minHeight: fillsProposedSize ? 0 : nil, maxHeight: fillsProposedSize ? .infinity : nil)
            .clipShape(clipShape)
            .accessibilityHidden(true)
            .task(id: photoData) {
                thumbnail = await makeThumbnail()
            }
    }

    @ViewBuilder
    private var content: some View {
        if let thumbnail {
            Image(decorative: thumbnail, scale: displayScale)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                Rectangle().fill(.journalCobaltSoft)
                Text(placeholderText)
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(.journalCobalt)
                    .minimumScaleFactor(Typography.minimumScaleFactor)
            }
        }
    }

    private var fillsProposedSize: Bool {
        shape == .hero || shape == .tile
    }

    private var clipShape: some SwiftUI.Shape {
        switch shape {
        case .circle:
            UnevenRoundedRectangle(cornerRadii: .init(topLeading: side / 2, bottomLeading: side / 2,
                                                      bottomTrailing: side / 2, topTrailing: side / 2))
        case .square, .tile:
            UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.small, bottomLeading: Radius.small,
                                                      bottomTrailing: Radius.small, topTrailing: Radius.small))
        case .arched:
            UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.arch, bottomLeading: Radius.small,
                                                      bottomTrailing: Radius.small, topTrailing: Radius.arch))
        case .hero:
            UnevenRoundedRectangle(cornerRadii: .init(topLeading: Radius.large, bottomLeading: Radius.medium,
                                                      bottomTrailing: Radius.medium, topTrailing: Radius.large))
        }
    }

    private func makeThumbnail() async -> CGImage? {
        guard let photoData else { return nil }
        do {
            return try await PhotoProcessor().thumbnail(from: photoData, pointSize: side, scale: displayScale)
        } catch {
            Logger.photos.error("Thumbnail failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}

#Preview("Placeholders") {
    HStack(spacing: Spacing.m) {
        PhotoThumbnailView(photoData: nil, placeholderText: "BI")
        PhotoThumbnailView(photoData: nil, placeholderText: "S", shape: .arched, side: Sizing.dishRowPhoto)
    }
    .padding()
}

#Preview("Accessibility size") {
    PhotoThumbnailView(photoData: nil, placeholderText: "HS")
        .padding()
        .environment(\.dynamicTypeSize, .accessibility3)
}

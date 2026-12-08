import SwiftUI

/// A 0–10 slider where 0 means "Unset" (shown as "—"). Drawn as a ruled track with a tick per score
/// instead of the system's glass slider; VoiceOver and UI tests still see a standard slider.
struct ScoreSliderView: View {
    let title: LocalizedStringKey
    @Binding var score: Int
    var tint: Color = .journalUmber
    var accessibilityIdentifier = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.callout.weight(.semibold))
                Spacer()
                scoreText
                    .font(.journalScore)
                    .foregroundStyle(score == ScoreRange.unset ? .journalMuted : tint)
            }
            ScoreTrack(score: $score, tint: tint)
                .accessibilityRepresentation {
                    Slider(value: sliderValue, in: 0...Double(ScoreRange.maximum), step: 1) {
                        Text(title)
                    }
                    .accessibilityValue(accessibilityValue)
                }
                .accessibilityIdentifier(accessibilityIdentifier)
        }
    }

    @ViewBuilder
    private var scoreText: some View {
        if score == ScoreRange.unset {
            Text("—")
                .accessibilityLabel(Text("Unset"))
        } else {
            Text(score, format: .number)
        }
    }

    private var accessibilityValue: Text {
        score == ScoreRange.unset ? Text("Unset") : Text("\(score) out of 10")
    }

    private var sliderValue: Binding<Double> {
        Binding(
            get: { Double(score) },
            set: { score = Int($0.rounded()) }
        )
    }
}

/// The slider's track: tap anywhere to jump to a score, or drag the thumb. Only the thumb starts a drag,
/// so a vertical swipe across the track still scrolls the form around it.
private struct ScoreTrack: View {
    @Binding var score: Int
    let tint: Color

    @State private var width: CGFloat = 0
    private static let coordinateSpace = "scoreTrack"

    private var usableWidth: CGFloat { max(0, width - Sizing.sliderThumb) }

    private var thumbOffset: CGFloat {
        usableWidth * CGFloat(score) / CGFloat(ScoreRange.maximum)
    }

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(.journalRule)
                .frame(height: Sizing.sliderTrackHeight)
            Capsule()
                .fill(tint)
                .frame(width: thumbOffset + Sizing.sliderThumb / 2, height: Sizing.sliderTrackHeight)
            ticks
            thumb
        }
        .frame(maxWidth: .infinity, minHeight: Sizing.minimumTapTarget)
        .contentShape(.rect)
        .coordinateSpace(.named(Self.coordinateSpace))
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .gesture(SpatialTapGesture().onEnded { score = score(at: $0.location.x) })
    }

    private var ticks: some View {
        HStack(spacing: 0) {
            ForEach(0...ScoreRange.maximum, id: \.self) { index in
                Rectangle()
                    .fill(.journalMuted)
                    .frame(width: Sizing.hairline, height: Sizing.sliderTickHeight)
                if index < ScoreRange.maximum { Spacer(minLength: 0) }
            }
        }
        .padding(.horizontal, Sizing.sliderThumb / 2)
        .allowsHitTesting(false)
    }

    private var thumb: some View {
        Circle()
            .fill(.journalPaper)
            .overlay(Circle().strokeBorder(tint, lineWidth: Sizing.stampStroke))
            .frame(width: Sizing.sliderThumb, height: Sizing.sliderThumb)
            .frame(width: Sizing.minimumTapTarget, height: Sizing.minimumTapTarget)
            .contentShape(.rect)
            .offset(x: thumbOffset - (Sizing.minimumTapTarget - Sizing.sliderThumb) / 2)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.coordinateSpace))
                .onChanged { score = score(at: $0.location.x) })
    }

    /// The nearest score to a point along the track.
    private func score(at x: CGFloat) -> Int {
        guard usableWidth > 0 else { return score }
        let fraction = (x - Sizing.sliderThumb / 2) / usableWidth
        return min(max(Int((fraction * CGFloat(ScoreRange.maximum)).rounded()), 0), ScoreRange.maximum)
    }
}

#Preview("Unset and set") {
    @Previewable @State var unset = 0
    @Previewable @State var set = 7
    VStack(spacing: Spacing.section) {
        ScoreSliderView(title: "Taste", score: $unset)
        ScoreSliderView(title: "Taste", score: $set)
    }
    .padding()
}

#Preview("Accessibility size") {
    @Previewable @State var score = 4
    ScoreSliderView(title: "Value", score: $score)
        .padding()
        .environment(\.dynamicTypeSize, .accessibility3)
}

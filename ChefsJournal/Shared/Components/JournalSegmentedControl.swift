import SwiftUI

/// An opaque segmented control used in place of the system's glass one: a ruled box with the chosen
/// segment filled in umber. Segments stack vertically when they don't fit side by side.
struct JournalSegmentedControl<Value: Hashable>: View {
    struct Segment: Identifiable {
        let value: Value
        let title: LocalizedStringResource

        var id: Value { value }
    }

    let title: LocalizedStringKey
    @Binding var selection: Value
    let segments: [Segment]
    var accessibilityIdentifier = ""

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) { segmentButtons }
            VStack(spacing: 0) { segmentButtons }
        }
        .background(.journalSurface)
        .clipShape(.rect(cornerRadius: Radius.small))
        .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(.journalRule, lineWidth: Sizing.hairline))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(title))
        .accessibilityIdentifier(accessibilityIdentifier)
    }

    private var segmentButtons: some View {
        ForEach(segments) { segment in
            let isSelected = segment.value == selection
            Button {
                withAnimation(Timing.controlChange) { selection = segment.value }
            } label: {
                Text(segment.title)
                    .font(.system(.subheadline, design: .serif).weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .journalPaper : .journalInk)
                    .lineLimit(1)
                    .padding(.horizontal, Spacing.s)
                    .frame(maxWidth: .infinity, minHeight: Sizing.minimumTapTarget)
                    .background(isSelected ? Color.journalUmber : .clear)
                    .contentShape(.rect)
            }
            .buttonStyle(JournalPressButtonStyle())
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}

#Preview("Two and three segments") {
    @Previewable @State var segment = 0
    @Previewable @State var score = "taste"
    VStack(spacing: Spacing.section) {
        JournalSegmentedControl(title: "Show", selection: $segment,
                                segments: [.init(value: 0, title: "Restaurants"), .init(value: 1, title: "Dishes")])
        JournalSegmentedControl(title: "Average", selection: $score, segments: [
            .init(value: "taste", title: "Taste"), .init(value: "price", title: "Price"),
            .init(value: "quantity", title: "Quantity"),
        ])
    }
    .padding()
    .background(.journalPaper)
}

#Preview("Accessibility size, dark") {
    @Previewable @State var segment = 1
    JournalSegmentedControl(title: "Show", selection: $segment,
                            segments: [.init(value: 0, title: "Restaurants"), .init(value: 1, title: "Dishes")])
        .padding()
        .background(.journalPaper)
        .environment(\.dynamicTypeSize, .accessibility3)
        .preferredColorScheme(.dark)
}

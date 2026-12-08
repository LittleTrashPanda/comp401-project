import SwiftUI

/// A visit's dish score, on the Journal and restaurant pages: every dish's taste, price and quantity
/// averaged, then averaged across the dishes. Filled umber like the dish-score blocks.
struct DishAverageStampView: View {
    /// "7.3", or nil when the visit has no dishes.
    let averageText: String?

    @ScaledMetric(relativeTo: .body) private var diameter = Sizing.scoreStamp

    var body: some View {
        Text(averageText ?? "–")
            .font(.journalScore)
            .minimumScaleFactor(Typography.minimumScaleFactor)
            .lineLimit(1)
            .foregroundStyle(.journalPaper)
            .padding(Spacing.xxs)
            .frame(width: diameter, height: diameter)
            .background(.journalUmber, in: .circle)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: Text {
        guard let averageText else { return Text("No dishes scored") }
        return Text("Dish average \(averageText) out of 10")
    }
}

#Preview("Scores and no dishes") {
    HStack(spacing: Spacing.m) {
        DishAverageStampView(averageText: "7.3")
        DishAverageStampView(averageText: "10.0")
        DishAverageStampView(averageText: nil)
    }
    .padding()
    .background(.journalPaper)
}

#Preview("Accessibility size") {
    DishAverageStampView(averageText: "8.7")
        .padding()
        .environment(\.dynamicTypeSize, .accessibility3)
}

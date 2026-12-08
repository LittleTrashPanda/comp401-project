import SwiftUI

/// The signature umber Taste | Price | Quantity block.
struct DishScoresView: View {
    enum Size {
        case regular
        case large
    }

    let taste: Int
    let price: Int
    let quantity: Int
    var size: Size = .regular

    var body: some View {
        HStack(spacing: 0) {
            column(title: "Taste", score: taste)
            divider
            column(title: "Price", score: price)
            divider
            // "Qty" keeps three columns narrow enough to sit beside a dish name; VoiceOver reads the full word.
            column(title: size == .large ? "Quantity" : "Qty", score: quantity)
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(.journalUmber, in: .rect(cornerRadius: Radius.small))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Taste \(taste) out of 10, price \(price) out of 10, quantity \(quantity) out of 10"))
    }

    private var divider: some View {
        Rectangle()
            .fill(.journalPaper.opacity(Sizing.disabledOpacity))
            .frame(width: Sizing.hairline)
    }

    private func column(title: LocalizedStringKey, score: Int) -> some View {
        VStack(spacing: Spacing.xxs) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .textCase(.uppercase)
                .tracking(Typography.eyebrowTracking)
                .lineLimit(1)
                .minimumScaleFactor(Typography.minimumScaleFactor)
            Text(score, format: .number)
                .font(size == .large ? .journalLargeScore : .journalScore)
        }
        .foregroundStyle(.journalPaper)
        .padding(.vertical, size == .large ? Spacing.s : Spacing.xs)
        .padding(.horizontal, size == .large ? Spacing.m : Spacing.xs)
        .frame(maxWidth: size == .large ? .infinity : nil)
    }
}

#Preview("Regular and large") {
    VStack(spacing: Spacing.m) {
        DishScoresView(taste: 7, price: 9, quantity: 6)
        DishScoresView(taste: 10, price: 6, quantity: 8, size: .large)
    }
    .padding()
    .background(.journalPaper)
}

#Preview("Accessibility size") {
    VStack(spacing: Spacing.m) {
        DishScoresView(taste: 7, price: 9, quantity: 6)
        DishScoresView(taste: 10, price: 6, quantity: 8, size: .large)
    }
    .padding()
    .environment(\.dynamicTypeSize, .accessibility3)
}

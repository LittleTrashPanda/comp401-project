import SwiftUI

/// One flagged dish in the banner: what and for whom, then which visit it was logged on.
struct HeadsUpLine: Hashable {
    /// e.g. "Calzone — contains gluten (Eliza)".
    let text: String
    /// e.g. "From the Nov 15, 2026 visit"; nil hides the second line.
    let detail: String?
}

/// Warning banner listing flagged dishes, or a calm "none" variant.
struct HeadsUpBannerView: View {
    /// Empty shows the "none" variant.
    let lines: [HeadsUpLine]

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            Image(systemName: lines.isEmpty ? "checkmark" : "exclamationmark.triangle")
                .foregroundStyle(lines.isEmpty ? .journalSuccess : .journalTerracotta)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(lines.isEmpty ? "Heads-up: none" : "Heads-up")
                    .font(.headline)
                if lines.isEmpty {
                    Text("No dishes here are flagged for your diners.")
                        .font(.footnote)
                        .foregroundStyle(.journalMuted)
                } else {
                    ForEach(lines, id: \.self) { line in
                        VStack(alignment: .leading, spacing: 0) {
                            Text(line.text)
                                .font(.callout)
                            if let detail = line.detail {
                                Text(detail)
                                    .font(.caption)
                                    .foregroundStyle(.journalMuted)
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.m)
        .background(lines.isEmpty ? Color.journalSuccess.opacity(Sizing.softFillOpacity) : .journalTerracottaSoft,
                    in: .rect(cornerRadius: Radius.medium))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Warning") {
    HeadsUpBannerView(lines: [
        HeadsUpLine(text: "Calzone — contains gluten (Eliza)", detail: "From the Nov 15, 2026 and Oct 16, 2026 visits"),
        HeadsUpLine(text: "Tiramisu — contains dairy (Liam and Eliza)", detail: "From the Nov 15, 2026 visit"),
    ])
        .padding()
}

#Preview("None") {
    HeadsUpBannerView(lines: [])
        .padding()
}

#Preview("Accessibility size") {
    HeadsUpBannerView(lines: [HeadsUpLine(text: "Calzone — contains gluten (Eliza)", detail: "From the Nov 15, 2026 visit")])
        .padding()
        .environment(\.dynamicTypeSize, .accessibility3)
}

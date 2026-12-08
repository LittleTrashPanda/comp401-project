import SwiftUI

/// An opaque search field in the style of the journal's text fields, used in place of the system
/// search bar so the Search tab has no glass.
struct JournalSearchField: View {
    let prompt: LocalizedStringKey
    @Binding var text: String
    var accessibilityIdentifier = ""

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.journalMuted)
                .accessibilityHidden(true)
            TextField(prompt, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityIdentifier(accessibilityIdentifier)
            if !text.isEmpty {
                Button("Clear search", systemImage: "xmark.circle.fill") { text = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.journalMuted)
                    .frame(minWidth: Sizing.minimumTapTarget, minHeight: Sizing.minimumTapTarget)
                    .buttonStyle(JournalPressButtonStyle())
            }
        }
        .padding(.leading, Spacing.s)
        .frame(minHeight: Sizing.minimumTapTarget)
        .background(.journalSurface, in: .rect(cornerRadius: Radius.small))
        .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(.journalRule, lineWidth: Sizing.hairline))
    }
}

#Preview("Empty and filled") {
    @Previewable @State var empty = ""
    @Previewable @State var filled = "Sakura"
    VStack(spacing: Spacing.m) {
        JournalSearchField(prompt: "Restaurant or dish", text: $empty)
        JournalSearchField(prompt: "Restaurant or dish", text: $filled)
    }
    .padding()
    .background(.journalPaper)
}

#Preview("Accessibility size, dark") {
    @Previewable @State var text = "Calzone"
    JournalSearchField(prompt: "Restaurant or dish", text: $text)
        .padding()
        .background(.journalPaper)
        .environment(\.dynamicTypeSize, .accessibility3)
        .preferredColorScheme(.dark)
}

import SwiftUI

/// A date row in the style of the journal's text fields. Tapping it opens a calendar on an opaque paper
/// sheet, in place of the compact date picker's glass pop-up.
struct JournalDateField: View {
    let title: LocalizedStringKey
    @Binding var date: Date
    let range: PartialRangeThrough<Date>

    @State private var isPicking = false

    var body: some View {
        Button { isPicking = true } label: {
            HStack {
                Text(title)
                    .foregroundStyle(.journalInk)
                Spacer()
                Text(date, format: .dateTime.day().month(.abbreviated).year())
                    .font(.system(.body, design: .serif))
                    .foregroundStyle(.journalUmber)
            }
            .padding(Spacing.s)
            .frame(minHeight: Sizing.minimumTapTarget)
            .background(.journalSurface, in: .rect(cornerRadius: Radius.small))
            .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(.journalRule, lineWidth: Sizing.hairline))
            .contentShape(.rect)
        }
        .buttonStyle(JournalPressButtonStyle())
        .accessibilityValue(Text(date, format: .dateTime.day().month(.wide).year()))
        .accessibilityHint(Text("Opens a calendar"))
        .sheet(isPresented: $isPicking) {
            NavigationStack {
                DatePicker(title, selection: $date, in: range, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .tint(.journalUmber)
                    .padding(.horizontal, Spacing.gutter)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isPicking = false }
                                .foregroundStyle(.journalUmber)
                        }
                        .journalToolbarItem()
                    }
            }
            .presentationDetents([.medium, .large])
            .journalSheetBackground()
        }
    }
}

#Preview("Date field") {
    @Previewable @State var date = Date.now
    JournalDateField(title: "Date", date: $date, range: ...Date.now)
        .padding()
        .background(.journalPaper)
}

#Preview("Accessibility size, dark") {
    @Previewable @State var date = Date.now
    JournalDateField(title: "Date", date: $date, range: ...Date.now)
        .padding()
        .background(.journalPaper)
        .environment(\.dynamicTypeSize, .accessibility3)
        .preferredColorScheme(.dark)
}

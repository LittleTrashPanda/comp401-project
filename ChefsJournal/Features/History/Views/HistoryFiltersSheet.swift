import SwiftData
import SwiftUI

/// The History filters. There is no Apply step: every picker edits the live filter, so results update behind the sheet.
struct HistoryFiltersSheet: View {
    @ObservedObject var viewModel: HistoryViewModel
    @Query(sort: \Diner.createdAt) private var diners: [Diner]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    if viewModel.filter.segment == .dishes {
                        dishScoreSection
                    }
                    Section {
                        sortPicker
                        lastVisitedPicker
                    }
                    Section {
                        visitTypePicker
                        dinerPicker
                        tagPicker
                        Toggle("Would order again", isOn: $viewModel.filter.wouldOrderAgainOnly)
                            .tint(.journalUmber)
                    }
                    Section {
                        Button("Reset all filters", systemImage: "arrow.counterclockwise", role: .destructive,
                               action: viewModel.resetFilters)
                            .foregroundStyle(viewModel.hasActiveFilters ? .journalTerracotta : .journalMuted)
                            .disabled(!viewModel.hasActiveFilters)
                    }
                }
                .journalListRow()
            }
            .fontDesign(.serif)
            .foregroundStyle(.journalInk)
            .tint(.journalUmber)
            .scrollContentBackground(.hidden)
            .background(.journalPaper)
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                .journalToolbarItem()
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .journalSheetBackground()
    }

    private var dishScoreSection: some View {
        Section {
            JournalSegmentedControl(title: "Average", selection: $viewModel.filter.dishScore,
                                    segments: HistoryFilter.DishScore.allCases.map {
                                        .init(value: $0, title: HistoryViewModel.title(for: $0))
                                    })
        } header: {
            Text("Average")
                .font(.journalEyebrow)
                .fontDesign(.default)
                .textCase(.uppercase)
                .tracking(Typography.eyebrowTracking)
                .foregroundStyle(.journalMuted)
        }
    }

    private var sortPicker: some View {
        FilterPickerRow(title: "Sort by", selection: $viewModel.filter.sort,
                        options: HistoryFilter.Sort.allCases) { HistoryViewModel.title(for: $0) }
    }

    private var lastVisitedPicker: some View {
        FilterPickerRow(title: "Last visited", selection: $viewModel.filter.lastVisitedOlderThan,
                        options: [nil] + HistoryFilter.LastVisited.allCases) { HistoryViewModel.title(for: $0) }
    }

    private var visitTypePicker: some View {
        FilterPickerRow(title: "Visit type", selection: $viewModel.filter.visitType,
                        options: [nil] + VisitType.allCases) { $0?.title ?? "Any" }
    }

    private var dinerPicker: some View {
        FilterPickerRow(title: "Diner", selection: $viewModel.filter.dinerID,
                        options: [nil] + diners.map(\.id)) { dinerName(for: $0) }
    }

    private var tagPicker: some View {
        FilterPickerRow(title: "Dietary tag", selection: $viewModel.filter.tag,
                        options: [nil] + viewModel.availableTags) { tagTitle(for: $0) }
    }

    private func dinerName(for id: UUID?) -> LocalizedStringResource {
        guard let id, let diner = diners.first(where: { $0.id == id }) else { return "Anyone" }
        return "\(diner.name)"
    }

    private func tagTitle(for tag: String?) -> LocalizedStringResource {
        guard let tag else { return "Any" }
        return "\(DietaryTag.title(for: tag))"
    }
}

/// A form row with a picker menu. The menu's label is drawn here, rather than by the system picker,
/// so the chosen value can use the journal's serif type.
private struct FilterPickerRow<Value: Hashable>: View {
    let title: LocalizedStringKey
    @Binding var selection: Value
    let options: [Value]
    let optionTitle: (Value) -> LocalizedStringResource

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { option in
                    Text(optionTitle(option)).tag(option)
                }
            }
        } label: {
            // The whole row opens the menu, as the system picker row does.
            HStack(spacing: Spacing.xxs) {
                Text(title)
                    .foregroundStyle(.journalInk)
                Spacer(minLength: Spacing.s)
                Text(optionTitle(selection))
                    .foregroundStyle(.journalUmber)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundStyle(.journalUmber)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(optionTitle(selection)))
    }
}

#Preview("Restaurants") {
    let container = PreviewData.makeContainer()
    HistoryFiltersSheet(viewModel: HistoryViewModel())
        .modelContainer(container)
}

#Preview("Dishes, filtered") {
    let container = PreviewData.makeContainer()
    let viewModel = HistoryViewModel()
    viewModel.filter.segment = .dishes
    viewModel.filter.wouldOrderAgainOnly = true
    return HistoryFiltersSheet(viewModel: viewModel)
        .modelContainer(container)
}

import SwiftData
import SwiftUI

/// One time a dish was ordered: its photo, scores and note, with Edit and Delete for just this entry.
/// Opened from this page's entries or from a Compare row for another restaurant.
/// It reads the journal itself so edits made from here show up straight away.
struct DishEntrySheet: View {
    let route: DishRoute
    let selection: DishEntrySelection
    @ObservedObject var viewModel: DishDetailViewModel

    @Query(sort: \Visit.date, order: .reverse) private var visits: [Visit]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let entry = viewModel.entryDisplay(withID: selection.id, in: visits)
        NavigationStack {
            Group {
                if let entry {
                    DishEntryDetails(entry: entry, photoData: storedEntry?.photoData,
                                     onViewAll: viewModel.isFromOtherRestaurant(entry, route: route)
                                         ? { viewModel.viewAllEntries(at: entry) } : nil,
                                     onDelete: { if let storedEntry { viewModel.requestDelete(storedEntry) } })
                } else {
                    EmptyStateView(systemImage: "fork.knife", title: "Entry not found",
                                   message: "This entry is no longer in your journal.")
                }
            }
            .background(.journalPaper)
            .navigationTitle(entry?.dishName ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
        }
        .modifier(DishDetailDialogs(viewModel: viewModel, deletionEmptiesPage: deletionEmptiesPage))
        .sheet(item: $viewModel.editorContext) { context in
            DishEditorSheet(context: context, suggestions: [], diners: viewModel.diners, onDone: viewModel.saveEdit)
        }
        .presentationDragIndicator(.visible)
        .journalSheetBackground()
    }

    private var storedEntry: DishEntry? {
        viewModel.entry(withID: selection.id, in: visits)
    }

    /// True when this is the only entry the page behind shows, so deleting it should close the page too.
    private var deletionEmptiesPage: Bool {
        let pageEntries = viewModel.display(for: visits, route: route)?.entries ?? []
        return pageEntries.count == 1 && pageEntries.first?.id == selection.id
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Done") { dismiss() }
        }
        .journalToolbarItem()
        if let storedEntry {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { viewModel.beginEditing(storedEntry) }
            }
            .journalToolbarItem()
        }
    }
}

private struct DishEntryDetails: View {
    let entry: DishEntryDisplay
    let photoData: Data?
    /// Set only for another restaurant's entry, opened from Compare.
    let onViewAll: (() -> Void)?
    let onDelete: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                if photoData != nil {
                    PhotoThumbnailView(photoData: photoData, placeholderText: "", shape: .hero, side: Sizing.heroPhotoSide)
                        .aspectRatio(Sizing.heroAspectRatio, contentMode: .fit)
                }
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(entry.placeTitle)
                        .font(.journalEyebrow)
                        .textCase(.uppercase)
                        .tracking(Typography.eyebrowTracking)
                        .foregroundStyle(.journalMuted)
                    Text(entry.date, format: .dateTime.weekday(.wide).day().month(.wide).year())
                        .font(.journalCardTitle)
                        .foregroundStyle(.journalInk)
                        .accessibilityAddTraits(.isHeader)
                }
                ScoreTagsView(taste: entry.tasteScore, price: entry.priceScore, quantity: entry.quantityScore)
                DishEntryFacts(entry: entry)
                if !entry.note.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        SectionHeading(title: "Note")
                        Text(entry.note)
                            .font(.system(.body, design: .serif))
                            .foregroundStyle(.journalInk)
                    }
                }
                if let onViewAll {
                    Button(action: onViewAll) {
                        Label {
                            Text("View all \(entry.dishName) entries at \(entry.restaurantName)")
                                .multilineTextAlignment(.center)
                        } icon: {
                            Image(systemName: "list.bullet")
                        }
                    }
                        .buttonStyle(OutlineButtonStyle())
                        .padding(.top, Spacing.s)
                        .accessibilityIdentifier("viewAllEntriesButton")
                }
                Button("Delete this entry", systemImage: "trash", role: .destructive, action: onDelete)
                    .buttonStyle(OutlineButtonStyle(tint: .journalTerracotta))
                    .padding(.top, onViewAll == nil ? Spacing.s : 0)
                    .accessibilityIdentifier("deleteEntryButton")
            }
            .padding(.horizontal, Spacing.gutter)
            .padding(.vertical, Spacing.m)
        }
    }
}

/// Would-order-again, who ordered it and its dietary tags, when known.
private struct DishEntryFacts: View {
    let entry: DishEntryDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            OrderAgainLabel(wouldOrderAgain: entry.wouldOrderAgain)
            if let orderedByName = entry.orderedByName {
                Label("Ordered by \(orderedByName)", systemImage: "person")
                    .font(.subheadline)
                    .foregroundStyle(.journalInk)
            }
            if !entry.tagTitles.isEmpty {
                FlowLayout {
                    ForEach(entry.tagTitles, id: \.self) { ChipView($0) }
                }
            }
        }
    }
}

/// The delete confirmation and error alerts, shown over the entry's sheet.
struct DishDetailDialogs: ViewModifier {
    @ObservedObject var viewModel: DishDetailViewModel
    let deletionEmptiesPage: Bool

    func body(content: Content) -> some View {
        content
            .alert("Delete this entry?", isPresented: deletionBinding) {
                Button("Delete Entry", role: .destructive) { viewModel.confirmDeleteDish(leavesPageEmpty: deletionEmptiesPage) }
                if viewModel.pendingDishIsLastInVisit {
                    Button("Delete Whole Visit", role: .destructive) { viewModel.confirmDeleteVisit(leavesPageEmpty: deletionEmptiesPage) }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(viewModel.pendingDishIsLastInVisit
                     ? "This is the only dish in its visit. You can delete just this entry, or the whole visit."
                     : "This removes it from that visit. Other entries are not affected.")
            }
            .alert("Something went wrong", isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
    }

    private var deletionBinding: Binding<Bool> {
        Binding(get: { viewModel.dishPendingDeletion != nil },
                set: { if !$0, viewModel.dishPendingDeletion != nil { viewModel.dishPendingDeletion = nil } })
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil },
                set: { if !$0, viewModel.errorMessage != nil { viewModel.errorMessage = nil } })
    }
}

#Preview("Entry") {
    let container = PreviewData.makeContainer()
    let store = JournalStore(modelContext: container.mainContext)
    let viewModel = DishDetailViewModel(store: store)
    let route = DishRoute(restaurantName: "Bella Italia", dishName: "Calzone")
    let visits = (try? container.mainContext.fetch(FetchDescriptor<Visit>())) ?? []
    let entryID = viewModel.display(for: visits, route: route)?.entries.first?.id ?? UUID()
    return DishEntrySheet(route: route, selection: DishEntrySelection(id: entryID), viewModel: viewModel)
        .modelContainer(container)
}

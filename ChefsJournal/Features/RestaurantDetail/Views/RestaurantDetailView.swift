import SwiftData
import SwiftUI

struct RestaurantDetailView: View {
    @StateObject private var viewModel: RestaurantDetailViewModel
    @Query private var visits: [Visit]
    @Environment(\.dismiss) private var dismiss

    private static let topAnchor = "top"

    /// `visitID` is the visit to show first, e.g. the Journal row that was tapped; nil shows the latest.
    init(store: any JournalStoreProtocol, restaurantID: UUID, visitID: UUID? = nil) {
        _viewModel = StateObject(wrappedValue: RestaurantDetailViewModel(store: store, selectedVisitID: visitID))
        _visits = Query(filter: #Predicate<Visit> { $0.restaurant?.id == restaurantID }, sort: \Visit.date, order: .reverse)
    }

    var body: some View {
        let display = viewModel.display(for: visits)
        ScrollViewReader { scroller in
            ScrollView {
                content(display, scroller: scroller)
            }
        }
        .background(.journalPaper)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let current = visit(withID: display.currentVisitID) {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { viewModel.beginEditing(current) }
                }
                .journalToolbarItem()
            }
        }
        .modifier(RestaurantDetailDialogs(viewModel: viewModel, visitCount: visits.count,
                                          restaurantDeletion: RestaurantDetailViewModel.deletionPrompt(for: display)))
        .sheet(item: $viewModel.editContext) { context in
            NewVisitSheet(store: viewModel.store, mode: .edit(context.visit, draft: context.draft))
        }
        .fullScreenCover(item: $viewModel.mapScreen) { screen in
            switch screen {
            case let .picker(mode):
                LocationPickerView(mode: mode) { location in
                    viewModel.saveLocation(location, for: visits.first?.restaurant)
                }
            case let .directions(location):
                DirectionsMapView(restaurantName: display.name, destination: location)
            }
        }
        .onChange(of: viewModel.didRemoveRestaurant) { _, removed in if removed { dismiss() } }
        .onChange(of: visits.isEmpty) { _, isEmpty in if isEmpty { dismiss() } }
    }

    private func content(_ display: RestaurantDetailDisplay, scroller: ScrollViewProxy) -> some View {
        LazyVStack(alignment: .leading, spacing: Spacing.section) {
            RestaurantHeaderView(display: display)
                .id(Self.topAnchor)
            HeadsUpBannerView(lines: display.headsUpLines)
            RestaurantLocationSection(
                location: display.location,
                onDirections: { location in viewModel.showDirections(to: location) },
                onPick: { viewModel.beginPickingLocation(current: display.location) }
            )
            RestaurantDishesSection(restaurantName: display.name, visitDateText: display.currentVisitDateText,
                                    visitHasNoDishes: display.currentVisitHasNoDishes, dishes: display.dishes,
                                    chips: display.filterChips, selection: $viewModel.dishFilter)
            RestaurantVisitsSection(
                rows: display.visits,
                onSelect: { row in
                    viewModel.selectVisit(row.id)
                    // Back up to the top so the newly chosen visit's dishes are in view.
                    withAnimation { scroller.scrollTo(Self.topAnchor, anchor: .top) }
                },
                onEdit: { row in if let visit = visit(withID: row.id) { viewModel.beginEditing(visit) } },
                onDelete: { row in if let visit = visit(withID: row.id) { viewModel.requestDelete(visit) } }
            )
            Button("Delete Restaurant", systemImage: "trash", role: .destructive) {
                viewModel.requestDeleteRestaurant(visits.first?.restaurant)
            }
            .buttonStyle(OutlineButtonStyle(tint: .journalTerracotta))
            .accessibilityIdentifier("deleteRestaurantButton")
        }
        .padding(.horizontal, Spacing.gutter)
        .padding(.bottom, Spacing.section)
    }

    private func visit(withID id: UUID?) -> Visit? {
        visits.first { $0.id == id }
    }
}

/// The visit and restaurant delete confirmations.
private struct RestaurantDetailDialogs: ViewModifier {
    @ObservedObject var viewModel: RestaurantDetailViewModel
    let visitCount: Int
    let restaurantDeletion: RestaurantDeletionPrompt

    func body(content: Content) -> some View {
        content
            .alert("Delete this visit?", isPresented: deletionBinding) {
                Button("Delete", role: .destructive) { viewModel.confirmDelete(remainingVisitCount: visitCount) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(visitCount <= 1
                     ? "This is the only visit here, so the restaurant will be removed from your journal too."
                     : "This removes the visit and every dish logged in it.")
            }
            .alert(Text(restaurantDeletion.title), isPresented: restaurantDeletionBinding) {
                Button("Delete Restaurant and Dishes", role: .destructive, action: viewModel.confirmDeleteRestaurant)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(restaurantDeletion.message)
            }
            .alert("Something went wrong", isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
    }

    private var deletionBinding: Binding<Bool> {
        Binding(get: { viewModel.visitPendingDeletion != nil }, set: { if !$0, viewModel.visitPendingDeletion != nil { viewModel.visitPendingDeletion = nil } })
    }

    private var restaurantDeletionBinding: Binding<Bool> {
        Binding(get: { viewModel.restaurantPendingDeletion != nil },
                set: { if !$0, viewModel.restaurantPendingDeletion != nil { viewModel.restaurantPendingDeletion = nil } })
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil }, set: { if !$0, viewModel.errorMessage != nil { viewModel.errorMessage = nil } })
    }
}

#Preview("Six visits") {
    let container = PreviewData.makeContainer()
    let bella = PreviewData.restaurantID(named: "Bella Italia", in: container)
    NavigationStack {
        RestaurantDetailView(store: JournalStore(modelContext: container.mainContext), restaurantID: bella)
    }
    .modelContainer(container)
}

#Preview("One visit") {
    let container = PreviewData.makeContainer()
    let sakura = PreviewData.restaurantID(named: "Sakura Sushi", in: container)
    NavigationStack {
        RestaurantDetailView(store: JournalStore(modelContext: container.mainContext), restaurantID: sakura)
    }
    .modelContainer(container)
}

#Preview("Long note, accessibility size") {
    let container = PreviewData.makeContainer()
    let sakura = PreviewData.restaurantID(named: "Sakura Sushi", in: container)
    NavigationStack {
        RestaurantDetailView(store: JournalStore(modelContext: container.mainContext), restaurantID: sakura)
    }
    .modelContainer(container)
    .environment(\.dynamicTypeSize, .accessibility3)
}

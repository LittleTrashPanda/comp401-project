import Combine
import Foundation
import os

@MainActor
final class DishDetailViewModel: ObservableObject {
    @Published var selectedEntry: DishEntrySelection?
    /// Another restaurant's page for this dish, pushed once the entry sheet has closed.
    @Published var otherRestaurantRoute: DishRoute?
    @Published var editorContext: DishEditorContext?
    @Published var dishPendingDeletion: DishEntry?
    @Published var errorMessage: String?
    @Published private(set) var shouldDismiss = false
    @Published private(set) var diners: [DinerOption] = []

    private let store: any JournalStoreProtocol
    private var entryBeingEdited: DishEntry?
    private var routeAfterSheetCloses: DishRoute?

    init(store: any JournalStoreProtocol) {
        self.store = store
    }

    // MARK: Display

    func display(for visits: [Visit], route: DishRoute, now: Date = .now) -> DishDetailDisplay? {
        Self.makeDisplay(from: visits.map(VisitSnapshot.init), route: route, now: now)
    }

    static func makeDisplay(from visits: [VisitSnapshot], route: DishRoute, now: Date,
                            locale: Locale = .autoupdatingCurrent) -> DishDetailDisplay? {
        let dishKey = route.dishName.matchingKey
        let restaurantKey = route.restaurantName.matchingKey
        let allDishes = visits.flatMap(\.dishes)
        let instances = allDishes
            .filter { $0.matchingKey == dishKey && $0.restaurantName.matchingKey == restaurantKey }
            .sorted { $0.date > $1.date }
        guard let latest = instances.first else { return nil }
        let averageTaste = RestaurantStatsCalculator.average(of: instances.map(\.tasteScore)) ?? 0
        let averagePrice = RestaurantStatsCalculator.average(of: instances.map(\.priceScore)) ?? 0
        let averageQuantity = RestaurantStatsCalculator.average(of: instances.map(\.quantityScore)) ?? 0
        return DishDetailDisplay(
            name: latest.name,
            restaurantName: latest.restaurantName,
            averageTasteText: ScoreFormatting.average(averageTaste, locale: locale),
            averagePriceText: ScoreFormatting.average(averagePrice, locale: locale),
            averageQuantityText: ScoreFormatting.average(averageQuantity, locale: locale),
            lastOrderedText: latest.date.lastVisitedDescription(relativeTo: now).string(in: locale),
            flagTexts: flagTexts(for: instances, locale: locale),
            entries: instances.map(entryDisplay(for:)),
            comparison: DishComparison.rows(for: route.dishName, currentRestaurantName: latest.restaurantName,
                                            dishes: allDishes)
        )
    }

    /// Each flag once across every entry, with everyone it was marked a problem for.
    static func flagTexts(for instances: [DishSnapshot], locale: Locale = .autoupdatingCurrent) -> [String] {
        let flags = instances.flatMap(\.flags)
        let dinersByTag = Dictionary(grouping: flags, by: \.tag).mapValues { sameTag in
            Set(sameTag.flatMap(\.problemFor).map(\.name)).sorted()
        }
        return dinersByTag
            .map { tag, diners in
                let title = DietaryTag.title(for: tag, locale: locale)
                guard !diners.isEmpty else { return title }
                let names = diners.formatted(.list(type: .and).locale(locale))
                return String(localized: "\(title) (\(names))", locale: locale)
            }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private static func entryDisplay(for dish: DishSnapshot) -> DishEntryDisplay {
        DishEntryDisplay(
            id: dish.id, dishName: dish.name, restaurantName: dish.restaurantName, date: dish.date, placeTitle: placeTitle(name: dish.restaurantName, area: dish.restaurantArea),
            note: dish.note, tasteScore: dish.tasteScore, priceScore: dish.priceScore,
            quantityScore: dish.quantityScore,
            wouldOrderAgain: dish.wouldOrderAgain, hasPhoto: dish.hasPhoto, orderedByName: dish.orderedBy?.name,
            tagTitles: dish.flags.map { DietaryTag.title(for: $0.tag) }
        )
    }

    static func placeTitle(name: String, area: String) -> String {
        area.isEmpty ? name : String(localized: "\(name) – \(area)")
    }

    // MARK: Entries

    func loadDiners() {
        do {
            diners = try store.diners().map(DinerOption.init)
        } catch {
            Logger.persistence.error("Loading diners failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }

    func entry(withID id: UUID, in visits: [Visit]) -> DishEntry? {
        visits.lazy.flatMap { $0.dishes ?? [] }.first { $0.id == id }
    }

    /// Any entry in the journal, so Compare rows for other restaurants can open the same sheet.
    func entryDisplay(withID id: UUID, in visits: [Visit]) -> DishEntryDisplay? {
        guard let entry = entry(withID: id, in: visits), let visit = entry.visit else { return nil }
        return Self.entryDisplay(for: DishSnapshot(entry, visit: visit))
    }

    func select(_ row: ComparisonRow) {
        selectedEntry = DishEntrySelection(id: row.latestEntryID)
    }

    /// True for an entry from a different restaurant than the page's, opened from Compare.
    func isFromOtherRestaurant(_ entry: DishEntryDisplay, route: DishRoute) -> Bool {
        entry.restaurantName.matchingKey != route.restaurantName.matchingKey
    }

    /// Closes the sheet, then opens every entry of this dish at the entry's restaurant.
    func viewAllEntries(at entry: DishEntryDisplay) {
        routeAfterSheetCloses = DishRoute(restaurantName: entry.restaurantName, dishName: entry.dishName)
        selectedEntry = nil
    }

    /// Pushing while the sheet is still closing can be dropped, so the push waits for the sheet to finish.
    func entrySheetDidClose() {
        guard let route = routeAfterSheetCloses else { return }
        routeAfterSheetCloses = nil
        otherRestaurantRoute = route
    }

    func select(_ entry: DishEntryDisplay) {
        selectedEntry = DishEntrySelection(id: entry.id)
    }

    func beginEditing(_ entry: DishEntry) {
        entryBeingEdited = entry
        editorContext = DishEditorContext(index: 0, draft: DishDraft(entry: entry))
    }

    func saveEdit(_ draft: DishDraft) {
        guard let entry = entryBeingEdited else { return }
        entryBeingEdited = nil
        do {
            try store.updateDish(entry, with: draft)
        } catch {
            Logger.persistence.error("Updating a dish failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Deleting one entry

    func requestDelete(_ entry: DishEntry) {
        dishPendingDeletion = entry
    }

    /// True when the pending dish is the only one in its visit, so the alert also offers deleting the visit.
    var pendingDishIsLastInVisit: Bool {
        (dishPendingDeletion?.visit?.dishes?.count ?? 0) <= 1
    }

    /// `leavesPageEmpty` is true when the entry is the last one this page shows.
    func confirmDeleteDish(leavesPageEmpty: Bool) {
        guard let dish = dishPendingDeletion else { return }
        dishPendingDeletion = nil
        perform { try store.deleteDish(dish) }
        finishDeletion(leavesPageEmpty: leavesPageEmpty)
    }

    func confirmDeleteVisit(leavesPageEmpty: Bool) {
        guard let visit = dishPendingDeletion?.visit else { return }
        dishPendingDeletion = nil
        perform { try store.deleteVisit(visit) }
        finishDeletion(leavesPageEmpty: leavesPageEmpty)
    }

    /// Closes the entry's sheet, and the page too when no entries of the dish are left.
    private func finishDeletion(leavesPageEmpty: Bool) {
        guard errorMessage == nil else { return }
        selectedEntry = nil
        shouldDismiss = leavesPageEmpty
    }

    private func perform(_ operation: () throws -> Void) {
        do {
            try operation()
        } catch {
            Logger.persistence.error("Deleting failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }
}

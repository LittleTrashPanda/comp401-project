import Combine
import Foundation
import os

@MainActor
final class RestaurantDetailViewModel: ObservableObject {
    @Published var visitPendingDeletion: Visit?
    @Published var restaurantPendingDeletion: Restaurant?
    @Published var editContext: VisitEditContext?
    @Published var errorMessage: String?
    @Published private(set) var didRemoveRestaurant = false
    @Published var dishFilter = RestaurantDishFilter.all
    @Published var mapScreen: RestaurantMapScreen?
    /// The visit whose dishes are shown. Nil, or a visit that's since been deleted, falls back to the latest.
    @Published private(set) var selectedVisitID: UUID?

    let store: any JournalStoreProtocol

    init(store: any JournalStoreProtocol, selectedVisitID: UUID? = nil) {
        self.store = store
        self.selectedVisitID = selectedVisitID
    }

    // MARK: Display

    func display(for visits: [Visit], now: Date = .now) -> RestaurantDetailDisplay {
        let photos = Dictionary(visits.flatMap(\.orderedDishes).compactMap { dish in dish.photoData.map { (dish.id, $0) } },
                                uniquingKeysWith: { first, _ in first })
        return Self.makeDisplay(from: visits.map(VisitSnapshot.init), photos: photos, filter: dishFilter,
                                selectedVisitID: selectedVisitID, now: now)
    }

    static func makeDisplay(from visits: [VisitSnapshot], photos: [UUID: Data], filter: RestaurantDishFilter = .all,
                            selectedVisitID: UUID? = nil, now: Date,
                            locale: Locale = .autoupdatingCurrent) -> RestaurantDetailDisplay {
        let summary = RestaurantStatsCalculator.summary(for: visits)
        let newestFirst = visits.sorted { $0.date > $1.date }
        let current = newestFirst.first { $0.id == selectedVisitID } ?? newestFirst.first
        // The viewed visit leads the list; the rest follow newest first.
        let visitsInOrder = (current.map { [$0] } ?? []) + newestFirst.filter { $0.id != current?.id }
        let allDishes = visits.flatMap(\.dishes)
        let currentDishes = current?.dishes ?? []
        let filteredDishes = RestaurantStatsCalculator.rankedBestFirst(filter.apply(to: currentDishes))
        let average = { (score: Double) in ScoreFormatting.average(score, locale: locale) }
        let location = newestFirst.first?.restaurantLocation
        let town = location?.town ?? ""
        return RestaurantDetailDisplay(
            name: newestFirst.first?.restaurantName ?? "",
            area: town.isEmpty ? (newestFirst.first?.restaurantArea ?? "") : town,
            location: location,
            visitCountText: summary.visitCount.formatted(.number.locale(locale)),
            dishEntryCount: allDishes.count,
            averageDishScoreText: summary.averageDishScore.map(average) ?? "—",
            lastVisitedText: summary.lastVisited.map { $0.lastVisitedDescription(relativeTo: now).string(in: locale) } ?? "—",
            headsUpLines: HeadsUpCalculator.items(for: allDishes).map { $0.bannerLine(locale: locale) },
            currentVisitID: current?.id,
            currentVisitDateText: current.map { $0.date.formatted(.dateTime.day().month(.abbreviated).year().locale(locale)) } ?? "",
            currentVisitHasNoDishes: currentDishes.isEmpty,
            filterChips: filterChips(for: currentDishes, locale: locale),
            dishes: filteredDishes.map { dish in
                RestaurantDishRow(id: dish.id, name: dish.name, tasteScore: dish.tasteScore,
                                  priceScore: dish.priceScore, quantityScore: dish.quantityScore,
                                  wouldOrderAgain: dish.wouldOrderAgain, photoData: photos[dish.id])
            },
            visits: visitsInOrder.map { visit in
                RestaurantVisitRow(id: visit.id, date: visit.date, visitTypeText: visit.visitType.title.string(in: locale),
                                   isCurrent: visit.id == current?.id,
                                   dishAverageText: RestaurantStatsCalculator.dishAverage(of: visit.dishes).map(average),
                                   note: visit.note,
                                   dishNames: visit.dishes.map(\.name).joined(separator: ", "))
            }
        )
    }

    private static func filterChips(for dishes: [DishSnapshot], locale: Locale) -> [DishFilterChip] {
        let dinerNames = Dictionary(dishes.compactMap(\.orderedBy).map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        return RestaurantDishFilter.options(for: dishes).map { filter in
            switch filter {
            case .all: DishFilterChip(filter: filter, title: String(localized: "All dishes", locale: locale))
            case let .diner(id): DishFilterChip(filter: filter, title: dinerNames[id] ?? "")
            case let .tag(tag): DishFilterChip(filter: filter, title: DietaryTag.title(for: tag, locale: locale))
            }
        }
    }

    // MARK: Actions

    /// Shows another visit's dishes. The dish filter resets, since its diners and tags belonged to the last visit.
    func selectVisit(_ id: UUID) {
        selectedVisitID = id
        dishFilter = .all
    }

    /// "Delete Chipotle – Butler?" with how many visits and dish entries go with it, so it's clear
    /// what's lost and that other locations aren't affected.
    static func deletionPrompt(for display: RestaurantDetailDisplay, locale: Locale = .autoupdatingCurrent) -> RestaurantDeletionPrompt {
        let place = display.area.isEmpty ? display.name : String(localized: "\(display.name) – \(display.area)", locale: locale)
        let visits = inflected("^[\(display.visits.count) visit](inflect: true)", locale: locale)
        let dishes = inflected("^[\(display.dishEntryCount) dish entry](inflect: true)", locale: locale)
        return RestaurantDeletionPrompt(
            title: String(localized: "Delete \(place)?", locale: locale),
            message: String(localized: "This deletes \(visits) and \(dishes), including their photos and notes. This can't be undone.",
                            locale: locale)
        )
    }

    /// Pluralises the counted noun for the locale, e.g. "1 visit" but "5 visits".
    private static func inflected(_ text: String.LocalizationValue, locale: Locale) -> String {
        String(AttributedString(localized: text, locale: locale).characters)
    }

    func requestDeleteRestaurant(_ restaurant: Restaurant?) {
        restaurantPendingDeletion = restaurant
    }

    func confirmDeleteRestaurant() {
        guard let restaurant = restaurantPendingDeletion else { return }
        restaurantPendingDeletion = nil
        do {
            try store.deleteRestaurant(restaurant)
            didRemoveRestaurant = true
        } catch {
            Logger.persistence.error("Deleting a restaurant failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Location

    /// Adding starts at the current location; changing starts at the existing pin.
    func beginPickingLocation(current location: RestaurantLocation?) {
        mapScreen = .picker(location.map(LocationPickerMode.change) ?? .add)
    }

    func showDirections(to location: RestaurantLocation) {
        mapScreen = .directions(location)
    }

    func saveLocation(_ location: RestaurantLocation, for restaurant: Restaurant?) {
        mapScreen = nil
        guard let restaurant else { return }
        do {
            try store.updateLocation(location, for: restaurant)
        } catch {
            Logger.persistence.error("Saving a location failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }

    func beginEditing(_ visit: Visit) {
        editContext = VisitEditContext(visit: visit, draft: VisitDraft(visit: visit))
    }

    func requestDelete(_ visit: Visit) {
        visitPendingDeletion = visit
    }

    /// Deletes the pending visit. `remainingVisitCount` is the restaurant's visit count before deleting.
    func confirmDelete(remainingVisitCount: Int) {
        guard let visit = visitPendingDeletion else { return }
        visitPendingDeletion = nil
        do {
            try store.deleteVisit(visit)
            didRemoveRestaurant = remainingVisitCount <= 1
        } catch {
            Logger.persistence.error("Deleting a visit failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }
}

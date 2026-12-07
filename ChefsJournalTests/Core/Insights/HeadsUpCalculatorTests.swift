import Foundation
import Testing
@testable import ChefsJournal

struct HeadsUpCalculatorTests {
    private let eliza = DinerReference(id: UUID(), name: "Eliza")
    private let liam = DinerReference(id: UUID(), name: "Liam")
    private let gluten = DietaryTag.containsGluten.rawValue
    private let locale = Locale(identifier: "en_US")
    private let nov15 = Date(timeIntervalSince1970: 1_794_769_200)
    private let oct16 = Date(timeIntervalSince1970: 1_792_177_200)
    private let sep16 = Date(timeIntervalSince1970: 1_789_585_200)

    private func calzone(on date: Date, visitID: UUID = UUID()) -> DishSnapshot {
        DishSnapshot(name: "Calzone", date: date, visitID: visitID, flags: [FlagSnapshot(tag: gluten, problemFor: [eliza])])
    }

    @Test func tagWithoutProblemForProducesNoItem() {
        let roll = DishSnapshot(name: "California Roll", flags: [FlagSnapshot(tag: DietaryTag.containsShellfish.rawValue, problemFor: [])])
        #expect(HeadsUpCalculator.items(for: [roll]).isEmpty)
    }

    @Test func calzoneGlutenForElizaProducesOneItem() {
        let items = HeadsUpCalculator.items(for: [calzone(on: nov15)])
        #expect(items == [HeadsUpItem(dishName: "Calzone", tag: gluten, dinerNames: ["Eliza"], visitDates: [nov15])])
        #expect(items.first?.line(locale: locale) == "Calzone — contains gluten (Eliza)")
        #expect(items.first?.visitsLine(locale: locale) == "From the Nov 15, 2026 visit")
    }

    @Test func flagOnTwoVisitsNamesBothNewestFirst() {
        let item = HeadsUpCalculator.items(for: [calzone(on: oct16), calzone(on: nov15)]).first
        #expect(item?.visitDates == [nov15, oct16])
        #expect(item?.visitsLine(locale: locale) == "From the Nov 15, 2026 and Oct 16, 2026 visits")
    }

    @Test func flagOnManyVisitsCountsTheEarlierOnes() {
        let item = HeadsUpCalculator.items(for: [calzone(on: sep16), calzone(on: oct16), calzone(on: nov15)]).first
        #expect(item?.visitsLine(locale: locale) == "From the Nov 15, 2026 visit and 2 earlier visits")
    }

    @Test func twoFlaggedDishesOnOneVisitCountAsOneVisit() {
        let visitID = UUID()
        let item = HeadsUpCalculator.items(for: [calzone(on: nov15, visitID: visitID), calzone(on: nov15, visitID: visitID)]).first
        #expect(item?.visitDates == [nov15])
    }

    @Test func sameFlagOnTwoVisitsIsDeduplicated() {
        let first = DishSnapshot(name: "Calzone", flags: [FlagSnapshot(tag: gluten, problemFor: [eliza])])
        let second = DishSnapshot(name: "calzone ", flags: [FlagSnapshot(tag: gluten, problemFor: [eliza])])
        #expect(HeadsUpCalculator.items(for: [first, second]).count == 1)
    }

    @Test func twoDinersMergeIntoOneItem() {
        let first = DishSnapshot(name: "Tiramisu", flags: [FlagSnapshot(tag: DietaryTag.containsDairy.rawValue, problemFor: [liam])])
        let second = DishSnapshot(name: "Tiramisu", flags: [FlagSnapshot(tag: DietaryTag.containsDairy.rawValue, problemFor: [eliza])])
        let items = HeadsUpCalculator.items(for: [first, second])
        #expect(items.count == 1)
        #expect(items.first?.dinerNames == ["Eliza", "Liam"])
    }

    @Test func itemsAreSortedByDishName() {
        let dishes = [
            DishSnapshot(name: "Tiramisu", flags: [FlagSnapshot(tag: DietaryTag.containsDairy.rawValue, problemFor: [liam])]),
            DishSnapshot(name: "Calzone", flags: [FlagSnapshot(tag: gluten, problemFor: [eliza])]),
        ]
        #expect(HeadsUpCalculator.items(for: dishes).map(\.dishName) == ["Calzone", "Tiramisu"])
    }
}

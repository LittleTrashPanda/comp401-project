import Foundation
import Testing
@testable import ChefsJournal

struct BeenAWhileFinderTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
        return calendar
    }()

    /// Noon on a fixed day, so "next 5 PM" is later the same day.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 12)) ?? .now
    }

    /// One visit per score, each with a dish scoring that number for taste, price and quantity.
    private func restaurant(_ name: String, scores: [Int], lastVisitDaysAgo: Int) -> RestaurantSnapshot {
        let id = UUID()
        let visits = scores.enumerated().map { index, score in
            VisitSnapshot(date: now.addingTimeInterval(-86_400 * Double(lastVisitDaysAgo + (scores.count - 1 - index) * 10)),
                          restaurantID: id, restaurantName: name,
                          dishes: [DishSnapshot(tasteScore: score, priceScore: score, quantityScore: score)])
        }
        return RestaurantSnapshot(id: id, name: name, visits: visits)
    }

    private func plan(_ restaurants: [RestaurantSnapshot], alreadyReminded: Set<String> = []) -> BeenAWhilePlan {
        BeenAWhileFinder.plan(restaurants: restaurants, now: now, alreadyReminded: alreadyReminded, calendar: calendar)
    }

    private func fivePM(daysFromNow days: Int) -> Date? {
        calendar.date(byAdding: .day, value: days, to: now)
            .flatMap { calendar.date(bySettingHour: 17, minute: 0, second: 0, of: $0) }
    }

    @Test func favouriteIsRemindedAtFivePMOnTheDayItReachesThreeWeeks() {
        let found = plan([restaurant("A", scores: [9], lastVisitDaysAgo: 5)])
        #expect(found.reminders.map(\.fireDate) == [fivePM(daysFromNow: 16)])
    }

    @Test func averageBelowEightGetsNoReminder() {
        let found = plan([restaurant("A", scores: [8, 8, 8, 8, 8, 8, 8, 8, 8, 7], lastVisitDaysAgo: 30)])
        #expect(found.reminders.isEmpty)
        #expect(found.currentIDs.isEmpty)
    }

    @Test func alreadyDueFavouriteIsRemindedAtTheNextFivePM() {
        let found = plan([restaurant("A", scores: [8, 8], lastVisitDaysAgo: 21)])
        #expect(found.reminders.map(\.fireDate) == [fivePM(daysFromNow: 0)])
    }

    @Test func alreadyRemindedStretchIsNotRemindedAgain() throws {
        let hearthside = restaurant("Hearthside", scores: [9], lastVisitDaysAgo: 30)
        let id = try #require(plan([hearthside]).reminders.first?.id)

        let again = plan([hearthside], alreadyReminded: [id])

        #expect(again.reminders.isEmpty)
        #expect(again.currentIDs == [id])
    }

    @Test func overdueRemindersAreCappedAtTwoBestFirst() {
        let restaurants = [
            restaurant("Good", scores: [8], lastVisitDaysAgo: 40),
            restaurant("Best", scores: [10], lastVisitDaysAgo: 40),
            restaurant("Better", scores: [9], lastVisitDaysAgo: 40),
        ]
        #expect(plan(restaurants).reminders.map(\.restaurantName) == ["Best", "Better"])
    }

    @Test func nextReminderTimeRollsOverAfterFivePM() throws {
        let evening = try #require(calendar.date(bySettingHour: 18, minute: 0, second: 0, of: now))
        #expect(BeenAWhileFinder.nextReminderTime(after: evening, calendar: calendar) == fivePM(daysFromNow: 1))
    }
}

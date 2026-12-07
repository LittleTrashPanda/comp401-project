import Foundation
import Testing
@testable import ChefsJournal

@MainActor
struct PreviewDataTests {
    @Test func seedMatchesDescriptionExamples() throws {
        let now = Date.now
        let restaurants = RestaurantSnapshot.grouping(try PreviewData.visitSnapshots(now: now))
        let summaries = Dictionary(uniqueKeysWithValues: restaurants.map { ($0.name, RestaurantStatsCalculator.summary(for: $0.visits)) })

        let bella = try #require(summaries["Bella Italia"])
        #expect(bella.visitCount == 6)
        #expect(ScoreFormatting.average(try #require(bella.averageDishScore), locale: Locale(identifier: "en_US")) == "7.7")

        let hearthside = try #require(summaries["Hearthside Steakhouse"])
        #expect(hearthside.visitCount == 5)
        #expect(hearthside.averageDishScore == 8.0)

        let sakura = try #require(summaries["Sakura Sushi"])
        #expect(sakura.visitCount == 1)
        #expect(sakura.averageDishScore == 8.0)
        #expect(sakura.bestDishes.map(\.name) == ["California Roll"])
    }
}

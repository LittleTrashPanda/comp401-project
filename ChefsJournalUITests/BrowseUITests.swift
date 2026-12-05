import XCTest

final class BrowseUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testBellaShowsSteadyTrendAndHeadsUp() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        let bellaRow = app.buttons.matching(identifier: "journalVisitRow")
            .matching(NSPredicate(format: "label CONTAINS 'Bella Italia'")).firstMatch
        XCTAssertTrue(bellaRow.waitForExistence(timeout: 5))
        bellaRow.tap()

        XCTAssertTrue(app.staticTexts["Calzone — contains gluten (Eliza)"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["Trend: Steady"].exists)
    }

    @MainActor
    func testFiltersSheetAppliesDietaryTagImmediately() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        app.tabBars.buttons["History"].tap()
        app.buttons["Filters"].tap()
        // The sheet opens at half height; scroll so the lower pickers are on screen.
        app.collectionViews.firstMatch.swipeUp()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Dietary tag'")).firstMatch.tap()
        app.buttons["Contains gluten"].tap()

        let rows = app.buttons.matching(identifier: "historyRow")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(rows.firstMatch.label.contains("Bella Italia"))

        app.buttons["Reset all filters"].tap()
        app.buttons["Done"].tap()
        XCTAssertGreaterThan(rows.count, 1)
    }
}

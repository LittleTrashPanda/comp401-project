import XCTest

final class BrowseUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testBellaShowsHeadsUpAndNoExperienceHistory() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        let bellaRow = app.buttons.matching(identifier: "journalVisitRow")
            .matching(NSPredicate(format: "label CONTAINS 'Bella Italia'")).firstMatch
        XCTAssertTrue(bellaRow.waitForExistence(timeout: 5))
        bellaRow.tap()

        XCTAssertTrue(app.staticTexts["Calzone — contains gluten (Eliza)"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Experience history"].exists)
        XCTAssertTrue(app.staticTexts["Avg. dish score"].exists)
    }

    @MainActor
    func testFiltersSheetAppliesDietaryTagImmediately() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        app.tabBars.buttons["Search"].tap()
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

    @MainActor
    func testDeletingOneEntryKeepsTheOthers() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        app.tabBars.buttons["Search"].tap()
        app.buttons["Dishes"].tap()
        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText("Calzone")
        app.buttons.matching(identifier: "historyRow").firstMatch.tap()

        let entries = app.buttons.matching(identifier: "dishEntryRow")
        XCTAssertTrue(entries.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(entries.count, 2)
        entries.firstMatch.tap()
        app.buttons["deleteEntryButton"].tap()
        app.alerts.buttons["Delete Entry"].tap()

        XCTAssertTrue(app.staticTexts["Calzone"].waitForExistence(timeout: 5))
        XCTAssertEqual(entries.count, 1)
    }

    @MainActor
    func testCompareRowOpensOtherRestaurantsEntry() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        app.tabBars.buttons["Search"].tap()
        app.buttons["Dishes"].tap()
        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText("Sakura")
        app.buttons.matching(identifier: "historyRow").firstMatch.tap()

        let tokyoRow = app.buttons.matching(identifier: "compareRow")
            .matching(NSPredicate(format: "label BEGINSWITH 'Tokyo House'")).firstMatch
        XCTAssertTrue(tokyoRow.waitForExistence(timeout: 5))
        tokyoRow.tap()

        XCTAssertTrue(app.staticTexts["Fresh, but small for the price."].waitForExistence(timeout: 5))

        app.buttons["viewAllEntriesButton"].tap()
        XCTAssertTrue(app.staticTexts["Tokyo House"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "dishEntryRow").count, 1)
    }
}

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

        app.buttons["searchTab"].tap()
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

        app.buttons["searchTab"].tap()
        app.buttons["Dishes"].tap()
        app.textFields["historySearchField"].tap()
        app.textFields["historySearchField"].typeText("Calzone")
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

        app.buttons["searchTab"].tap()
        app.buttons["Dishes"].tap()
        app.textFields["historySearchField"].tap()
        app.textFields["historySearchField"].typeText("Sakura")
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

    @MainActor
    func testDeletingRestaurantRemovesItFromTheJournal() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        let bellaRows = app.buttons.matching(identifier: "journalVisitRow")
            .matching(NSPredicate(format: "label CONTAINS 'Bella Italia'"))
        XCTAssertTrue(bellaRows.firstMatch.waitForExistence(timeout: 5))
        bellaRows.firstMatch.tap()

        let deleteButton = app.buttons["deleteRestaurantButton"]
        while !deleteButton.isHittable { app.swipeUp() }
        deleteButton.tap()
        XCTAssertTrue(app.alerts["Delete Bella Italia – Midtown?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Delete Restaurant and Dishes"].tap()

        XCTAssertTrue(app.buttons["newLogButton"].waitForExistence(timeout: 5))
        XCTAssertEqual(bellaRows.count, 0)
    }

    @MainActor
    func testJournalRowOpensThatVisitAndOtherVisitsCanBeViewed() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedSampleData"]
        app.launch()

        // The latest Bella Italia visit had Carbonara, Calzone and Tiramisu.
        let bellaRow = app.buttons.matching(identifier: "journalVisitRow")
            .matching(NSPredicate(format: "label CONTAINS 'Bella Italia'")).firstMatch
        XCTAssertTrue(bellaRow.waitForExistence(timeout: 5))
        bellaRow.tap()
        XCTAssertTrue(app.staticTexts["Dishes this visit"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Calzone"].exists)

        // The third visit in the list only had Carbonara.
        let visitRows = app.buttons.matching(identifier: "visitRow")
        while !visitRows.element(boundBy: 2).isHittable { app.swipeUp() }
        XCTAssertTrue(visitRows.firstMatch.label.contains("Viewing"))
        visitRows.element(boundBy: 2).tap()

        XCTAssertTrue(app.staticTexts["Spaghetti Carbonara"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Calzone"].exists)
    }
}

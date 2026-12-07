import XCTest

final class LogVisitUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testLogMealAppearsAtTopOfJournal() {
        let app = XCUIApplication()
        // Skips the notification permission prompt that follows the first saved visit.
        app.launchArguments = ["-uiTesting", "-hasOfferedReminders", "YES"]
        app.launch()

        app.buttons["newLogButton"].firstMatch.tap()

        let search = app.textFields["restaurantSearchField"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Sakura Sushi")
        app.buttons["addRestaurantButton"].tap()

        app.buttons["primaryActionButton"].tap()

        app.buttons["addDishButton"].tap()
        let dishName = app.textFields["dishNameField"]
        XCTAssertTrue(dishName.waitForExistence(timeout: 5))
        dishName.tap()
        // Return dismisses the keyboard; on small screens it otherwise covers the sliders below,
        // and adjusting them would tap keyboard keys instead.
        dishName.typeText("California Roll\n")
        app.sliders["tasteSlider"].adjust(toNormalizedSliderPosition: 0.7)
        app.sliders["priceSlider"].adjust(toNormalizedSliderPosition: 0.9)
        app.sliders["quantitySlider"].adjust(toNormalizedSliderPosition: 0.6)
        app.buttons["dishDoneButton"].tap()

        app.buttons["primaryActionButton"].tap()

        let firstRow = app.buttons.matching(identifier: "journalVisitRow").firstMatch
        XCTAssertTrue(firstRow.waitForExistence(timeout: 5))
        XCTAssertTrue(firstRow.label.contains("Sakura Sushi"), "First row was: \(firstRow.label)")
    }
}

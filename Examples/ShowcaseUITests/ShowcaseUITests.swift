import XCTest

final class ShowcaseUITests: XCTestCase {
    @MainActor func testSelectionAndActions() {
        let app = XCUIApplication()
        app.launch()
        let day = app.buttons["sun.max"]
        XCTAssertTrue(day.waitForExistence(timeout: 5))
        day.tap()
        XCTAssertTrue(app.staticTexts["High noon"].waitForExistence(timeout: 3))
        day.press(forDuration: 0.15, thenDragTo: app.buttons["moon.stars"])
        XCTAssertTrue(app.staticTexts["Blue hour"].waitForExistence(timeout: 3))
        app.buttons["heart"].tap()
        XCTAssertTrue(app.buttons["heart.fill"].waitForExistence(timeout: 3))
        app.buttons["moon.stars"].tap()
        XCTAssertTrue(app.staticTexts["Blue hour"].waitForNonExistence(timeout: 3))
        app.buttons["sunrise"].tap()
        app.buttons["slider.horizontal.3"].tap()
        app.buttons["Open UIKit example"].tap()
        XCTAssertTrue(app.staticTexts["Library"].waitForExistence(timeout: 4))
        app.buttons["Next tab"].tap()
        XCTAssertTrue(app.staticTexts["Saved"].waitForExistence(timeout: 3))
        app.buttons["person"].tap()
        XCTAssertTrue(app.staticTexts["Profile"].waitForExistence(timeout: 3))
        app.buttons["xmark"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 4))
    }
}

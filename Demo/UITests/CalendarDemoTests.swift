import XCTest

@MainActor
final class CalendarDemoTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(large: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if large {
            app.launchArguments += [
                "-UIPreferredContentSizeCategoryName", UIContentSizeCategory.accessibilityLarge.rawValue,
            ]
        }
        app.launch()
        XCTAssertTrue(app.staticTexts["visible-month"].waitForExistence(timeout: 5))
    }

    func testBrowseMonths() {
        launch()
        let month = app.staticTexts["visible-month"]
        XCTAssertEqual(month.label, "March 2027")
        app.buttons["Next month"].tap()
        XCTAssertEqual(month.label, "April 2027")
        app.buttons["Previous month"].tap()
        XCTAssertEqual(month.label, "March 2027")
        // Span several cells rather than swiping within one date button.
        let y = app.buttons["day-11"].frame.midY / app.frame.height
        let right = app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: y))
        let left = app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: y))
        right.press(forDuration: 0.05, thenDragTo: left)
        XCTAssertTrue(month.wait(for: \.label, toEqual: "April 2027", timeout: 4))
        left.press(forDuration: 0.05, thenDragTo: right)
        XCTAssertTrue(month.wait(for: \.label, toEqual: "March 2027", timeout: 4))
    }

    func testSharedDate() {
        launch()
        app.buttons["day-11"].tap()
        XCTAssertTrue(app.staticTexts["Photo storage"].firstMatch.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["$44.75"].firstMatch.exists)
        let details = XCTAttachment(screenshot: app.screenshot())
        details.name = "Details"
        details.lifetime = .keepAlways
        add(details)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 4))
    }

    func testAccessibleList() {
        launch(large: true)
        XCTAssertFalse(app.buttons["day-11"].exists)
        let row = app.buttons["renewal-4"]
        row.tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 4))
    }
}

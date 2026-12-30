import XCTest

@MainActor
final class AppTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ arguments: String...) {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + arguments
        app.launch()
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    func testEveryPlaceOpens() {
        launch()
        XCTAssertTrue(app.navigationBars["Biscuit"].waitForExistence(timeout: 20))
        let shot = NSPredicate(format: "label CONTAINS 'Arthritis shot'")
        XCTAssertTrue(app.descendants(matching: .any).matching(shot).firstMatch.waitForExistence(timeout: 5))
        capture("Calendar")

        app.tabBars.buttons["Records"].tap()
        XCTAssertTrue(element("records.list").waitForExistence(timeout: 5))
        capture("Records")

        app.tabBars.buttons["Scan"].tap()
        XCTAssertTrue(app.staticTexts["Scan a document"].waitForExistence(timeout: 5))
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(app.staticTexts["Scan a document"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["Records"].isSelected)

        app.tabBars.buttons["Ask"].tap()
        XCTAssertTrue(app.staticTexts["Ask about Biscuit"].waitForExistence(timeout: 5))
    }

    func testFirstLaunchHasNoAnimal() {
        launch("-empty")
        XCTAssertTrue(app.staticTexts["Welcome"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.tabBars.firstMatch.exists)
        capture("First launch")
    }
}

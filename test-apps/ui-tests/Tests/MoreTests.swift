import XCTest

final class MoreTests: XCTestCase {
    let app = XCUIApplication()

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app.launchArguments += ["-tab", "More"]
        app.launch()
    }

    func testAlert() {
        app.buttons["Show alert"].tap()
        let alert = app.alerts["Delete everything?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 2))
        XCTAssertTrue(alert.staticTexts["You can't undo this."].exists)
        XCTAssertEqual(alert.buttons.count, 2)
        alert.buttons["Delete"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 2))
        XCTAssertEqual(app.staticTexts["answer"].label, "Deleted")
    }

    func testSheet() {
        app.buttons["Show sheet"].tap()
        XCTAssertTrue(app.staticTexts["Inside the sheet"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["Show alert"].isHittable)
        app.buttons["Close"].tap()
        XCTAssertTrue(app.staticTexts["Inside the sheet"].waitForNonExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Show alert"].isHittable)
    }

    func testWaiting() {
        app.buttons["Load"].tap()
        XCTAssertFalse(app.staticTexts["Loaded"].exists)
        XCTAssertTrue(app.activityIndicators["spinner"].exists)
        XCTAssertTrue(app.staticTexts["Loaded"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.activityIndicators["spinner"].exists)
    }

    func testGestures() {
        // iOS calls a label with a tap recognizer a button.
        let area = app.descendants(matching: .any)["gesture"]
        area.doubleTap()
        XCTAssertEqual(area.label, "Double tap")
        area.press(forDuration: 1.2)
        XCTAssertEqual(area.label, "Long press")
    }

    func testPermission() {
        app.buttons["Ask to notify"].tap()
        let question = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        // The system asks only once for each install.
        if question.waitForExistence(timeout: 3) { question.buttons["Allow"].tap() }
        XCTAssertTrue(app.staticTexts["Allowed"].waitForExistence(timeout: 3))
    }

    func testScreenshot() {
        let picture = app.screenshot()
        XCTAssertGreaterThan(picture.pngRepresentation.count, 1000)
        XCTAssertEqual(picture.image.size.width, app.frame.width, accuracy: 1)
        let attachment = XCTAttachment(screenshot: picture)
        attachment.name = "More"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testLaunchPerformance() { measure(metrics: [XCTApplicationLaunchMetric()]) { XCUIApplication().launch() } }
}

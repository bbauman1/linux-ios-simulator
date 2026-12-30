import XCTest

/// Prints the elements of each screen as XCUITest sees them, to compare Apple's simulator with tapsim. These tests check nothing.
final class ElementsTests: XCTestCase {
    private func open(_ tab: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-tab", tab]
        app.launch()
        return app
    }
    private func show(_ name: String, _ app: XCUIApplication) {
        print("ELEMENTS \(name)\n\(app.debugDescription)\nEND")
        let words = XCTAttachment(string: app.debugDescription)
        words.name = name
        words.lifetime = .keepAlways
        add(words)
    }

    func testItems() {
        let app = open("Items")
        show("items", app)
        app.cells.firstMatch.swipeLeft()
        show("items-swiped", app)
        app.swipeUp()
        app.swipeUp()
        show("items-scrolled", app)
        app.cells.element(boundBy: 3).tap()
        sleep(1)
        show("detail", app)
    }
    /// Only the SwiftUI app has this screen.
    func testGroups() {
        let app = open("Groups")
        show("groups", app)
        for name in ["combined", "tapped", "busy", "contained", "ignored", "button", "named"] {
            print("FOUND \(name): text \(app.staticTexts["\(name)Text"].exists), anything \(app.descendants(matching: .any)["\(name)Text"].exists)")
        }
    }
    func testForm() {
        let app = open("Form")
        show("form", app)
        app.textFields["name"].tap()
        app.textFields["name"].typeText("Anna")
        sleep(1)
        show("form-typing", app)
    }
    func testMore() {
        let app = open("More")
        show("more", app)
        app.buttons["Show alert"].tap()
        sleep(1)
        show("alert", app)
        app.alerts.buttons["Cancel"].tap()
        app.buttons["Load"].tap()
        show("loading", app)
        app.buttons["Show sheet"].tap()
        sleep(1)
        show("sheet", app)
    }
}

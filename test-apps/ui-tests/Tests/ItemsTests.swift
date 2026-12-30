import XCTest

/// These run against the UIKit app and the SwiftUI app, which show the same things.
final class ItemsTests: XCTestCase {
    let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launch()
    }

    func testListShowsItems() {
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.navigationBars["Items"].exists)
        XCTAssertTrue(app.staticTexts["Item 1"].exists)
        XCTAssertFalse(app.staticTexts["Item 99"].exists)
        XCTAssertGreaterThan(app.cells.count, 5)
        XCTAssertTrue(app.cells.firstMatch.staticTexts["Item 1"].exists)
        XCTAssertTrue(app.cells.containing(.staticText, identifier: "Item 3").element.exists)
    }

    func testPushAndGoBack() {
        app.staticTexts["Item 2"].tap()
        let detail = app.staticTexts["detail"]
        XCTAssertTrue(detail.waitForExistence(timeout: 3))
        XCTAssertEqual(detail.label, "Detail of Item 2")
        XCTAssertTrue(app.navigationBars["Item 2"].exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Items"].waitForExistence(timeout: 3))
    }

    func testAddItem() {
        app.buttons["add"].tap()
        app.navigationBars["Items"].buttons["Add"].tap()
        XCTAssertTrue(app.staticTexts["New 2"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["New 1"].exists)
    }

    func testSwipeToDelete() {
        app.cells.containing(.staticText, identifier: "Item 1").element.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts["Item 1"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Item 2"].exists)
    }

    func testScrolling() {
        let last = app.staticTexts["Item 40"]
        var swipes = 0
        while !last.exists || !last.isHittable, swipes < 10 { app.swipeUp(); swipes += 1 }
        XCTAssertTrue(last.isHittable)
        XCTAssertGreaterThan(swipes, 0)
        last.tap()
        XCTAssertTrue(app.staticTexts["Detail of Item 40"].waitForExistence(timeout: 3))
    }

    func testPredicates() {
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Item'")).count > 5)
        let third = app.staticTexts.element(matching: NSPredicate(format: "label == %@", "Item 3"))
        expectation(for: NSPredicate(format: "exists == true"), evaluatedWith: third)
        waitForExpectations(timeout: 3)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] 'nothing like it'")).firstMatch.exists == false)
    }

    func testTabs() {
        XCTAssertEqual(app.tabBars.buttons.count, 3)
        XCTAssertTrue(app.tabBars.buttons["Items"].isSelected)
        app.tabBars.buttons["More"].tap()
        XCTAssertTrue(app.buttons["Show alert"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.tabBars.buttons["More"].isSelected)
        XCTAssertFalse(app.tabBars.buttons["Items"].isSelected)
    }
}

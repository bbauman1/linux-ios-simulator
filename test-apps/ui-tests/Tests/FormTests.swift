import XCTest

final class FormTests: XCTestCase {
    var app: XCUIApplication!

    @MainActor override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-tab", "Form"]
        app.launchEnvironment["START_TEXT"] = "From the test"
        app.launch()
    }

    func testLaunchEnvironment() { XCTAssertEqual(app.staticTexts["greeting"].label, "From the test") }

    func testTyping() {
        let name = app.textFields["name"], greet = app.buttons["Greet"]
        XCTAssertFalse(greet.isEnabled)
        XCTAssertEqual(name.placeholderValue, "Name")
        name.tap()
        name.typeText("Annn")
        name.typeText(XCUIKeyboardKey.delete.rawValue)
        name.typeText("a")
        XCTAssertEqual(name.value as? String, "Anna")
        XCTAssertTrue(greet.isEnabled)
        greet.tap()
        XCTAssertEqual(app.staticTexts["greeting"].label, "Hello, Anna!")
    }

    func testReturnKey() {
        let name = app.textFields["name"]
        name.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 2))
        name.typeText("Bo\n")
        XCTAssertTrue(app.staticTexts["Submitted Bo"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.keyboards.element.waitForNonExistence(timeout: 2))
    }

    func testSecureField() {
        let password = app.secureTextFields["password"]
        password.tap()
        password.typeText("secret")
        XCTAssertEqual(password.value as? String, "••••••")
    }

    func testSwitch() {
        let notify = app.switches["Notify"]
        XCTAssertEqual(notify.value as? String, "0")
        // In SwiftUI the switch is a part of its row.
        (notify.switches.firstMatch.exists ? notify.switches.firstMatch : notify).tap()
        XCTAssertEqual(notify.value as? String, "1")
        XCTAssertTrue(app.staticTexts["Notifications on"].exists)
    }

    func testSlider() {
        app.sliders["volume"].adjust(toNormalizedSliderPosition: 0.9)
        let volume = Int(app.staticTexts["volumeText"].label.split(separator: " ").last ?? "") ?? 0
        XCTAssertTrue((80...100).contains(volume), "\(volume)")
    }

    func testStepper() {
        app.buttons["Increment"].tap()
        app.buttons["Increment"].tap()
        app.buttons["Decrement"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Count 1"].exists)  // in SwiftUI the label of the stepper
    }

    func testSegments() {
        let sizes = app.segmentedControls.firstMatch
        XCTAssertTrue(sizes.buttons["Small"].isSelected)
        sizes.buttons["Large"].tap()
        XCTAssertTrue(sizes.buttons["Large"].isSelected)
        XCTAssertTrue(app.staticTexts["Size Large"].exists)
    }

    func testPickerWheel() {
        app.pickerWheels.element.adjust(toPickerWheelValue: "Cherry")
        XCTAssertTrue(app.staticTexts["Fruit Cherry"].waitForExistence(timeout: 2))
    }

    func testScrollToEnd() {
        app.scrollViews.firstMatch.swipeUp(velocity: .fast)
        app.scrollViews.firstMatch.swipeUp(velocity: .fast)
        XCTAssertTrue(app.staticTexts["end"].isHittable)
    }
}

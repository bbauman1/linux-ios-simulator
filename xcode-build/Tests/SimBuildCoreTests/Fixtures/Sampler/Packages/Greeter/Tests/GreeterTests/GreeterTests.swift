import XCTest
@testable import Greeter

final class GreeterTests: XCTestCase {
    func testGreets() {
        XCTAssertTrue(Greeter.greet("Linux").contains("Linux"))
    }
}

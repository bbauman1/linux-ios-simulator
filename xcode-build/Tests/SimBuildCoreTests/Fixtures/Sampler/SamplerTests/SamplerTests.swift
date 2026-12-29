import Kit
import XCTest
@testable import Sampler

class SharedTests: XCTestCase {
    func testInherited() {
        XCTAssertEqual(triple(2), 6)
    }
}

final class SamplerTests: SharedTests {
    private var prepared = false

    override func setUp() {
        prepared = true
    }

    func testUsesInternalCode() {
        XCTAssertTrue(prepared)
        XCTAssertFalse(RowView().title.isEmpty)
    }

    func testFindsResourcesOfTheAppAndTheTests() throws {
        XCTAssertNotNil(Bundle.main.url(forResource: "words", withExtension: "txt"))
        XCTAssertNotNil(Bundle(for: Self.self).url(forResource: "fixture", withExtension: "json"))
        XCTAssertEqual(Bundle.main.bundleIdentifier, "dev.simulator.sampler")
    }

    func testAsync() async throws {
        try await Task.sleep(nanoseconds: 1_000)
    }

    #if os(iOS)
    func testRunsAsIOS() {}
    #else
    func testRunsAsLinux() { XCTFail("not iOS") }
    #endif

    func testFailsWhenAsked() {
        XCTAssertNil(ProcessInfo.processInfo.environment["SAMPLER_FAIL"], "asked to fail")
    }

    /* func testCommentedOut() { */
    func helper(testNothing: Int) {}
    private func testPrivate() { XCTFail("private methods are not tests") }
}

@MainActor final class MainActorTests: XCTestCase {
    func testOnMainActor() { XCTAssertTrue(Thread.isMainThread) }
    func testOnMainActorAsync() async { await Task.yield() }
}

import Testing
import XCTest
@testable import SwiftUIApp

/// Unit tests that need the app to run.
final class SwiftUIAppTests: XCTestCase {
    func testAppIsRunning() {
        XCTAssertEqual(Bundle.main.bundleIdentifier, "dev.simref.SwiftUIApp")
        XCTAssertFalse(UIApplication.shared.connectedScenes.isEmpty)
    }
    func testMainQueueWhileTestWaits() {
        let done = expectation(description: "done")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { DispatchQueue.main.async { done.fulfill() } }
        wait(for: [done], timeout: 5)
    }
}

@MainActor struct RunningApp {
    @Test func waits() async throws { try await Task.sleep(for: .milliseconds(20)) }
}

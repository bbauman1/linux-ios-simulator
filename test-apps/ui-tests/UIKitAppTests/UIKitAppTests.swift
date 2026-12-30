import Testing
import XCTest
@testable import UIKitApp

/// Unit tests that need the app to run.
final class UIKitAppTests: XCTestCase {
    @MainActor private var tabs: UITabBarController {
        get throws {
            let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
            return try XCTUnwrap(scene.windows.first?.rootViewController as? UITabBarController)
        }
    }

    @MainActor func testAppIsRunning() throws {
        XCTAssertTrue(UIApplication.shared.delegate is AppDelegate)
        XCTAssertEqual(UIApplication.shared.applicationState, .active)
        XCTAssertEqual(Bundle.main.bundleIdentifier, "dev.simref.UIKitApp")
        XCTAssertEqual(try tabs.viewControllers?.count, 3)
    }

    @MainActor func testAppGoesOnWhileTestWaits() throws {
        let navigation = try XCTUnwrap(tabs.viewControllers?.first as? UINavigationController)
        let items = try XCTUnwrap(navigation.topViewController as? ItemsViewController)
        items.tableView(items.tableView, didSelectRowAt: IndexPath(row: 2, section: 0))
        let pushed = expectation(description: "pushed")
        func look() {
            if navigation.transitionCoordinator == nil, navigation.topViewController?.viewIfLoaded?.window != nil { pushed.fulfill() } else { DispatchQueue.main.async { look() } }
        }
        look()
        wait(for: [pushed], timeout: 5)
        XCTAssertEqual(navigation.topViewController?.title, "Item 3")
        navigation.popToRootViewController(animated: false)
        XCTAssertTrue(navigation.topViewController === items)
    }

    @MainActor func testAnimationEnds() throws {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10)), done = expectation(description: "done"), start = Date()
        try tabs.view.addSubview(view)
        UIView.animate(withDuration: 0.3) { view.alpha = 0 } completion: { _ in done.fulfill() }
        waitForExpectations(timeout: 5)
        XCTAssertGreaterThan(Date().timeIntervalSince(start), 0.25)
        view.removeFromSuperview()
    }

    @MainActor func testAsync() async throws {
        let view = try XCTUnwrap(tabs.view)
        view.alpha = 0.9
        try await Task.sleep(nanoseconds: 50_000_000)
        await withCheckedContinuation { done in UIView.animate(withDuration: 0.1, animations: { view.alpha = 1 }) { _ in done.resume() } }
        XCTAssertEqual(view.alpha, 1)
    }

    func testExpectedFailures() {
        XCTExpectFailure("in a block") { XCTFail("known") }
        XCTExpectFailure("may work", strict: false) {}
        XCTExpectFailure("until the end")
        XCTFail("also known")
    }
}

@MainActor struct RunningApp {
    @Test func delegate() { #expect(UIApplication.shared.delegate is AppDelegate) }
    @Test func waits() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = try #require(scene.windows.first)
        await withCheckedContinuation { done in UIView.transition(with: window, duration: 0.1, animations: {}) { _ in done.resume() } }
        #expect(window.isKeyWindow)
    }
}

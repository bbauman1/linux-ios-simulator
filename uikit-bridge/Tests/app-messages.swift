import SwiftUI
import UIKit

// The app's notifications as types, and results that differ by version.
@MainActor func sequence(_ values: [Int]) -> some AsyncSequence<Int, Never> & Sendable {
    if #available(iOS 26.0, *) { return AsyncStream { for v in values { $0.yield(v) }; $0.finish() } } else { return AsyncStream { $0.finish() }.map { (v: Int) in v } }
}
struct Break: ToolbarContent {
    var body: some ToolbarContent {
        if #available(iOS 26.0, *) { return ToolbarSpacer(.fixed) } else { return ToolbarItem { EmptyView() } }
    }
}
@main final class Test: UIResponder, UIApplicationDelegate {
    var tokens: [NotificationCenter.ObservationToken] = [], heard = 0
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        tokens.append(NotificationCenter.default.addObserver(for: UIApplication.DidReceiveMemoryWarningMessage.self) { [weak self] _ in self?.heard += 1 })
        tokens.append(NotificationCenter.default.addObserver(of: UIApplication.shared, for: .willTerminate) { [weak self] _ in self?.heard += 10 })
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: application)
        NotificationCenter.default.post(name: UIApplication.willTerminateNotification, object: application)
        _ = Break().body
        Task { @MainActor in
            var sum = 0; for await v in sequence([1, 2, 3]) { sum += v }
            let passed = heard == 11 && sum == 6
            print(passed ? "app-messages: passed" : "FAILED \(heard) \(sum)"); exit(passed ? 0 : 1)
        }
        return true
    }
}

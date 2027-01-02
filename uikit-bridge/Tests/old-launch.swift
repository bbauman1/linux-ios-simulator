// An app delegate from before launch options: iOS calls applicationDidFinishLaunching where the newer method is missing.
import UIKit

@main class AppDelegate: UIResponder, UIApplicationDelegate {
    func applicationDidFinishLaunching(_ application: UIApplication) { print("old-launch: passed"); exit(0) }
    func applicationDidBecomeActive(_ application: UIApplication) { fatalError("applicationDidFinishLaunching wasn't called") }
}

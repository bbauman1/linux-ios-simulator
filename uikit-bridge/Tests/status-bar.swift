// What SwiftUI views want of the status bar reaches the app's page.
import SwiftUI
import UIKit

final class Model: ObservableObject { @Published var isHidden = true }
struct Page: View {
    @ObservedObject var model: Model
    var body: some View { Text("Hello").statusBarHidden(model.isHidden).persistentSystemOverlays(model.isHidden ? .hidden : .automatic) }
}
@MainActor final class Delegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    private var failures = 0
    private func check(_ name: String, _ ok: Bool) { if !ok { print("FAILED \(name)"); failures += 1 } }
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let model = Model(), page = UIHostingController(rootView: Page(model: model)), window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = page
        window.makeKeyAndVisible()
        self.window = window
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.check("hidden from the start", page.prefersStatusBarHidden && window.windowScene?.statusBarManager?.isStatusBarHidden == true)
            self.check("no bar for swiping home", page.prefersHomeIndicatorAutoHidden)
            model.isHidden = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.check("shown again", !page.prefersStatusBarHidden && window.windowScene?.statusBarManager?.isStatusBarHidden == false)
                self.check("the bar for swiping home is back", !page.prefersHomeIndicatorAutoHidden)
                print(self.failures == 0 ? "status-bar: all passed" : "status-bar: \(self.failures) failed")
                exit(self.failures == 0 ? 0 : 1)
            }
        }
        return true
    }
}
@main enum Test { static func main() { UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Delegate.self)) } }

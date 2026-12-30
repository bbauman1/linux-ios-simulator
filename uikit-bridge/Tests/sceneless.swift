// An app without scenes in its Info.plist: it still has one, and its app delegate hears of everything.
import UIKit

@MainActor var heard: [String] = []
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        heard.append("launched")
        NotificationCenter.default.addObserver(forName: UIScene.didActivateNotification, object: nil, queue: nil) { _ in MainActor.assumeIsolated { heard.append("scene active") } }
        window = UIWindow(frame: UIScreen.main.bounds); if window!.windowScene != nil { heard.append("window in scene") }; window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { MainActor.assumeIsolated { self.check() } }
        return true
    }
    func applicationDidBecomeActive(_ application: UIApplication) { heard.append("active") }
    func check() {
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let ok = heard == ["launched", "window in scene", "scene active", "active"] && scene?.screen.bounds.width == UIScreen.main.bounds.width && scene?.delegate == nil
            && scene?.activationState == .foregroundActive && window!.windowScene === scene && scene?.windows == [window!] && scene?.keyWindow == window
        print(ok ? "sceneless: all passed" : "FAILED sceneless: \(heard) \(String(describing: scene))")
        exit(ok ? 0 : 1)
    }
}

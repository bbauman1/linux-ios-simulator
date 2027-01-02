// A SwiftUI app with a UIKit app delegate: what each hears of the launch, and in which order.
import SwiftUI
import UIKit

@MainActor var heard: [String] = []
final class AppDelegate: UIResponder, UIApplicationDelegate, ObservableObject {
    @Published var name = "delegate"
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        heard.append("launched"); application.registerForRemoteNotifications(); return true
    }
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: nil, sessionRole: session.role)
        c.delegateClass = SceneDelegate.self
        // The session has the configuration of Info.plist already
        heard.append("scene \(options.urlContexts.count)\(session.configuration.role == session.role ? "" : " of no kind")")
        return c
    }
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: any Error) { heard.append("no pushes") }
}
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {}
    func sceneDidBecomeActive(_ scene: UIScene) { heard.append("active") }
}
struct Screen: View {
    @EnvironmentObject var delegate: AppDelegate
    var body: some View { Text(delegate.name).onAppear { heard.append("view of \(delegate.name)") } }
}
@main struct Test: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    init() {
        heard.append("init")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { MainActor.assumeIsolated(Self.check) }
    }
    var body: some Scene { WindowGroup { Screen() } }
    @MainActor static func check() {
        let rect = NSValue(cgRect: CGRect(x: 1, y: 2, width: 3, height: 4))
        let ok = heard.prefix(3) == ["init", "launched", "scene 0"] && Set(heard.dropFirst(3)) == ["active", "view of delegate", "no pushes"]
            && UIApplication.shared.delegate is AppDelegate && UIApplication.shared.keyWindow?.windowScene != nil
            && UIApplication.shared.canOpenURL(URL(string: "https://example.com")!) && rect.cgRectValue.height == 4 && UIResponder.keyboardWillShowNotification == UIApplication.keyboardWillShowNotification
        print(ok ? "delegate: all passed" : "FAILED delegate: \(heard)")
        exit(ok ? 0 : 1)
    }
}

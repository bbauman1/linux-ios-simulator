import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UINavigationController(rootViewController: makePage())
        window.makeKeyAndVisible()
        self.window = window
    }
}

/// The page comes from the launch argument `-page sections|waterfall|outline`.
@MainActor private func makePage() -> UIViewController {
    switch UserDefaults.standard.string(forKey: "page") {
    case "waterfall": WaterfallViewController()
    case "outline": OutlineViewController()
    default: SectionsViewController()
    }
}

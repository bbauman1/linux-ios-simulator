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

    /// The page comes from the launch argument `-page`.
    private func makePage() -> UIViewController {
        switch UserDefaults.standard.string(forKey: "page") {
        case "editing-grouped": EditingViewController(style: .insetGrouped)
        case "select": SelectViewController(style: .plain)
        case "index": IndexViewController(style: .plain)
        case "drag": DragViewController(style: .plain)
        case "refresh": RefreshViewController(title: nil, pulled: 0)
        case "refresh-title": RefreshViewController(title: "Updated today", pulled: 0)
        case "refresh-40": RefreshViewController(title: nil, pulled: 40)
        case "refresh-80": RefreshViewController(title: nil, pulled: 80)
        case "dots": DotsViewController()
        case "controls": ControlsViewController()
        case "empty": UnavailableViewController(.empty)
        case "empty-buttons": UnavailableViewController(.buttons)
        case "loading": UnavailableViewController(.loading)
        case "no-results": UnavailableViewController(.search)
        case "search": SearchViewController(tokens: false)
        case "tokens": SearchViewController(tokens: true)
        case "lists": ListsViewController()
        default: EditingViewController(style: .plain)
        }
    }
}

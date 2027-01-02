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
        window.rootViewController = makePage()
        window.makeKeyAndVisible()
        self.window = window
    }
}

/// The page comes from the launch argument `-page controls|merge|bars|search|find|expand|toolbar|flip|turned|faded|accent|bar-tint|own-views|hosted-bars|press|filled|solid|tinted`.
@MainActor private func makePage() -> UIViewController {
    switch UserDefaults.standard.string(forKey: "page") {
    case "merge": MergeViewController()
    case "bars": BarsController()
    case "search": SearchTabsController()
    case "find": UINavigationController(rootViewController: SearchableStripesViewController(title: "Find"))
    case "expand": SearchTabsController(activatesSearch: true)
    case "toolbar": ToolbarController()
    case "keyboard-menu": KeyboardMenuController(title: "Keyboard")
    case "flip": UINavigationController(rootViewController: FlipController())
    case "turned": TurnedController()
    case "faded": FadedController()
    case "accent": AccentController()
    case "search-bars": SearchBarsController()
    case "bar-tint": BarTintController()
    case "own-views": OwnViewsController()
    case "hosted-bars": UINavigationController(rootViewController: HostedBarsController())
    case "press": PressController()
    case "filled": FilledController()
    case "solid": SolidController()
    case "tinted": TintedController()
    default: ControlsViewController()
    }
}

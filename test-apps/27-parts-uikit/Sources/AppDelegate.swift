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
        case "list": ListViewController(appearance: .insetGrouped)
        case "list-grouped": ListViewController(appearance: .grouped)
        case "list-plain": ListViewController(appearance: .plain)
        case "paging": PagingViewController()
        case "menus": MenusViewController()
        case "buttons": CloseViewController()
        case "title": TitleViewController()
        case "fields": FieldsViewController()
        default: BlurViewController()
        }
    }
}

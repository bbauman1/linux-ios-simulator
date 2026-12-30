import UIKit

// -page cube | layer | compute | particles. -time 1.5 stops the clock there, for screenshots.
@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let page = UserDefaults.standard.string(forKey: "page") ?? "cube"
        let controller: UIViewController
        switch page {
        case "layer": controller = LayerViewController()
        case "compute": controller = MetalViewController(title: "Compute", renderer: ComputeRenderer.self)
        case "particles": controller = MetalViewController(title: "Particles", renderer: ParticleRenderer.self)
        default: controller = MetalViewController(title: "Cube", renderer: CubeRenderer.self)
        }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UINavigationController(rootViewController: controller)
        window.makeKeyAndVisible()
        self.window = window
    }
}

enum Clock {
    static let fixed = UserDefaults.standard.object(forKey: "time") != nil ? UserDefaults.standard.double(forKey: "time") : nil
    private static let start = CACurrentMediaTime()
    static var now: Double { fixed ?? CACurrentMediaTime() - start }
}

// An app with a scene delegate that also makes a window in its app delegate: only the scene's window shows.
import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        window = UIWindow(windowScene: scene as! UIWindowScene)
        window!.rootViewController = UIViewController()
        window!.makeKeyAndVisible()
    }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    var failures = 0
    func expect(_ name: String, _ ok: Bool) { if !ok { print("FAILED \(name)"); failures += 1 } }
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIViewController()
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { MainActor.assumeIsolated { self.check() } }
        return true
    }
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let it = UISceneConfiguration(name: nil, sessionRole: session.role)
        it.delegateClass = SceneDelegate.self
        return it
    }
    func check() {
        let scene = UIApplication.shared.connectedScenes.first as! UIWindowScene, main = (scene.delegate as! SceneDelegate).window!
        expect("the scene's window is key", scene.keyWindow === main && main.isKeyWindow && !window!.isKeyWindow)
        expect("the other one has no scene", window!.windowScene == nil && scene.windows == [main])
        expect("and isn't on the screen", window!.layer.superlayer == nil && main.layer.superlayer != nil)
        let later = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        later.makeKeyAndVisible()
        expect("nor is a later one", later.layer.superlayer == nil && main.isKeyWindow)
        later.windowScene = scene
        expect("until it gets the scene", later.layer.superlayer != nil && scene.windows.contains(later))
        print(failures == 0 ? "twowindows: all passed" : "twowindows: \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
}

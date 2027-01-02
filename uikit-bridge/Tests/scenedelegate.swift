import Combine
import SwiftUI
import UIKit

// A list that gets its rows from a publisher received on the main run loop has them at its first layout.
final class ListPage: UIViewController {
    var rows = 0, first = -1, waiting: AnyCancellable?
    override func viewDidLoad() {
        super.viewDidLoad()
        waiting = Just(3).receive(on: RunLoop.main).sink { [weak self] in self?.rows += $0 }
    }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); if first < 0 { first = rows } }
}
// SwiftUI gives every view the app's delegate and the scene's, if they can be observed. The scene's is a plain NSObject here.
@Observable @MainActor final class SceneDelegate: NSObject, UIWindowSceneDelegate, Sendable {
    var width = 0.0
    var connected = false
    var heard = 0
    @ObservationIgnored var front: UIWindow?
    override init() { super.init(); width = 7 }
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        connected = true
        // A window that the app shows here stays in front of SwiftUI's own
        front = (scene as? UIWindowScene).map(UIWindow.init(windowScene:))
        front?.rootViewController = ListPage()
        front?.isHidden = false
        (scene as? UIWindowScene)?.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (scene: UIWindowScene, _) in print(scene.title ?? "") }
        // A handler for anything that has traits, as a scene and the screen do
        (scene as? UIWindowScene)?.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { [weak self] (it: any UITraitEnvironment, _: UITraitCollection) in
            if it.traitCollection.userInterfaceStyle == .dark { self?.heard += 1 }
        }
    }
}
final class AppDelegate: UIResponder, UIApplicationDelegate, ObservableObject {
    @Published var name = "app"
    func application(_ a: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: nil, sessionRole: session.role)
        c.delegateClass = SceneDelegate.self
        return c
    }
}
struct Page: View {
    @Environment(SceneDelegate.self) private var scene
    @EnvironmentObject private var app: AppDelegate
    var body: some View {
        Text("a").onAppear {
            let window = UIApplication.shared.connectedScenes.first as? UIWindowScene, all: [any UITraitEnvironment] = [UIScreen.main, window!]
            window!.traitOverrides.userInterfaceStyle = .dark
            let list = scene.front?.rootViewController as? ListPage
            let passed = window!.windows.count == 2 && window!.windows.last === scene.front && scene.heard == 1 && all.count == 2 && scene.connected && scene.width == 7 && app.name == "app" && list?.first == 3 && list?.rows == 3
            print(passed ? "scenedelegate: passed" : "FAILED \(scene.heard) \(scene.connected) \(scene.width) \(app.name) \(list?.first ?? -2) \(list?.rows ?? -2)")
            exit(passed ? 0 : 1)
        }
    }
}
@main struct Test: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    var body: some Scene { WindowGroup { Page() } }
}

import UIKit

// What an app sets must be there after it was stopped and started again: at once, and also what it saves as it leaves the screen.
@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = SavingViewController()
        window?.makeKeyAndVisible()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        UserDefaults.standard.set(UserDefaults.standard.integer(forKey: "left") + 1, forKey: "left")
        try? "left".write(to: note, atomically: true, encoding: .utf8)
    }
}

let note = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("left.txt")

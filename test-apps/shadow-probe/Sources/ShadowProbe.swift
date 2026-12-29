// Shows a system menu over one flat colour, to measure how the menu's shadow and the panel change that colour.
// Launch arguments: -color RRGGBB, -menu 0 or 1 (default 1).
import UIKit

final class ProbeViewController: UIViewController {
    let button = UIButton(type: .custom)
    override func viewDidLoad() {
        super.viewDidLoad()
        let hex = Int(UserDefaults.standard.string(forKey: "color") ?? "ffffff", radix: 16) ?? 0xffffff
        view.backgroundColor = UIColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
        // An invisible button, so that nothing but the colour is under the shadow.
        button.frame = CGRect(x: 72, y: 300, width: 250, height: 44)
        button.menu = UIMenu(children: ["One", "Two", "Three", "Four"].map { UIAction(title: $0) { _ in } })
        button.showsMenuAsPrimaryAction = true
        view.addSubview(button)
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if (UserDefaults.standard.string(forKey: "menu") ?? "1") == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.button.performPrimaryAction() }
        }
    }
    override var prefersStatusBarHidden: Bool { true }
}

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = ProbeViewController()
        window?.makeKeyAndVisible()
        return true
    }
}

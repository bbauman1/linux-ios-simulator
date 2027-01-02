// Names from before Swift 4.2. tests/apps.sh type checks it as Swift 4.
import UIKit
@main class AppDelegate: UIResponder, UIApplicationDelegate {
  func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplicationLaunchOptionsKey: Any]? = nil) -> Bool {
    let v = UIView(); v.bringSubview(toFront: v); _ = UITableViewAutomaticDimension
    let a: [NSAttributedStringKey: Any] = [.foregroundColor: UIColor.red]; _ = a
    NotificationCenter.default.addObserver(self, selector: #selector(up), name: .UIKeyboardWillShow, object: nil)
    let b = UIButton(type: .system); b.addTarget(self, action: #selector(up), for: UIControlEvents.touchUpInside); _ = kCAGravityResize
    return application.applicationState == UIApplicationState.active
  }
  @objc func up() {}
}

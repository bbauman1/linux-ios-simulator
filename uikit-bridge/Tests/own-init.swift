import UIKit

// The parent has no `init()` for the subclass to override, and Objective-C's `init` still has to reach the subclass's own.
class BaseDelegate: UIResponder, UIApplicationDelegate {
    let name: String
    init(name: String) { self.name = name; super.init() }
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let model = UIKit._new(Model.self) as? Model
        // A view with only an `init()`: its appearance makes one
        Badge.appearance().inset = 7; Badge.appearance().backgroundColor = .red; Badge.appearance().words = "of all"
        let badge = Badge(); badge.words = "own"
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.addSubview(badge); window.makeKeyAndVisible()
        let passed = name == "own" && badge.made == "plain"  && badge.inset == 7 && badge.backgroundColor == .red && badge.words == "own" && a.delegate === self && model?.name == "model"
        print(passed ? "own-init: passed" : "FAILED \(name) \(model?.name ?? "none")")
        exit(passed ? 0 : 1)
    }
}
final class AppDelegate: BaseDelegate {
    @objc init() { super.init(name: "own") }
}
class BaseModel: NSObject { let name: String; init(name: String) { self.name = name } }
final class Model: BaseModel { @objc init() { super.init(name: "model") } }

class Badge: UIView {
    let made: String
    @objc dynamic var inset: CGFloat = 1
    @objc public dynamic var words: String? { get { label.text } set { label.text = newValue; setNeedsLayout() } }
    let label = UILabel()
    init() { made = "plain"; super.init(frame: .zero) }
    required init?(coder: NSCoder) { fatalError() }
}

@main enum Test {
    static func main() { exit(UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))) }
}

import UIKit

// The parent has no `init()` for the subclass to override, and Objective-C's `init` still has to reach the subclass's own.
class BaseDelegate: UIResponder, UIApplicationDelegate {
    let name: String
    init(name: String) { self.name = name; super.init() }
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let model = (NSClassFromString(NSStringFromClass(Model.self)) as! NSObject.Type).init() as? Model
        let passed = name == "own" && a.delegate === self && model?.name == "model"
        print(passed ? "own-init: passed" : "FAILED \(name) \(model?.name ?? "none")")
        exit(passed ? 0 : 1)
    }
}
final class AppDelegate: BaseDelegate {
    @objc init() { super.init(name: "own") }
}
class BaseModel: NSObject { let name: String; init(name: String) { self.name = name } }
final class Model: BaseModel { @objc init() { super.init(name: "model") } }

@main enum Test {
    static func main() { exit(UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))) }
}

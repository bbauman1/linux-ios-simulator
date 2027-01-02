import UIKit

// The parent has no `init()` for the subclass to override, and Objective-C's `init` still has to reach the subclass's own.
class BaseDelegate: UIResponder, UIApplicationDelegate {
    let name: String
    init(name: String) { self.name = name; super.init() }
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let model = UIKit._new(Model.self) as? Model
        let passed = name == "own" && a.delegate === self && model?.name == "model" && make(Line.self).tag == 7 && make(Page.self).title == "page" && make(Plain.self).tag == 0
        // A timer with a target waits for its interval before the first time too
        let clock = Clock(), timer = Timer.scheduledTimer(timeInterval: 0.2, target: clock, selector: #selector(Clock.tick), userInfo: nil, repeats: true)
        precondition(timer.fireDate.timeIntervalSinceNow > 0.1)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05)); precondition(clock.ticks == 0)
        timer.invalidate()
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
// As Runestone makes its views: the class has no init(frame:), and the generic code knows only UIView
@MainActor func make<View: UIView>(_ type: View.Type) -> View { View() }
@MainActor func make<Page: UIViewController>(_ type: Page.Type) -> Page { Page() }
final class Line: UIView {
    init() { super.init(frame: .zero); tag = 7 }
    required init?(coder: NSCoder) { fatalError() }
}
final class Page: UIViewController {
    init() { super.init(nibName: nil, bundle: nil); title = "page" }
    required init?(coder: NSCoder) { fatalError() }
}
final class Plain: UIView {}
final class Clock: NSObject { var ticks = 0; @objc func tick() { ticks += 1 } }

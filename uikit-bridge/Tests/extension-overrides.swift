import UIKit

// Objective-C lets a class override what an extension adds with @objc, and Swift on Linux doesn't. simrewrite makes it work.
extension UIViewController {
    @objc var isHidden: Bool { get { view.isHidden } set { view.isHidden = newValue } }
    @objc open var label: String { "controller" }
    @objc func greet(_ name: String) -> String { "hello " + name }
}
class Base: UIViewController {
    var asked = 0
    override var isHidden: Bool { get { asked += 1; return super.isHidden } set { asked += 10; super.isHidden = newValue } }
    override var label: String { "base, " + super.label }
}
final class Below: Base {
    override var label: String { get { "below, " + super.label } }
    override func greet(_ name: String) -> String { super.greet(name) + "!" }
}
final class Other: UIViewController {}

@main struct Test {
    @MainActor static func main() {
        let base = Base(), below = Below(), other = Other(), all: [UIViewController] = [base, below, other]
        for c in all { c.isHidden = true; precondition(c.view.isHidden && c.isHidden) }
        precondition(base.asked == 11 && below.asked == 11, "\(base.asked) \(below.asked)")
        precondition(all.map(\.label) == ["base, controller", "below, base, controller", "controller"], "\(all.map(\.label))")
        precondition(all.map { $0.greet("x") } == ["hello x", "hello x!", "hello x"])
        print("extension-overrides: all passed")
    }
}

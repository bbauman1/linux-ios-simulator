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
final class Split: Base {}
final class Field: UITextField {
    var given = 0
    weak override var delegate: UITextFieldDelegate? { get { super.delegate } set { given += 1; super.delegate = newValue } }
    override weak var preferredFocusedView: UIView? { self }
}
final class Typing: NSObject, UITextFieldDelegate {}
// Objects in storyboards that are no views
class Helper: NSObject { var woken = 0; override func awakeFromNib() { super.awakeFromNib(); woken += 1 } }
final class Second: Helper { override func awakeFromNib() { super.awakeFromNib(); woken += 10 } }
final class Third: Typed { var woken = 0; override func awakeFromNib() { woken += 1 } }
class Typed: NSObject {}
final class Space: NSLayoutConstraint { var woken = 0; override func awakeFromNib() { super.awakeFromNib(); woken += 1 } }
// These stand in an extension themselves
extension Split {
    override var label: String { "split, " + super.label }
    override func greet(_ name: String) -> String { super.greet(name) + "?" }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override func shouldPerformSegue(withIdentifier _: String, sender _: Any?) -> Bool { false }
}
// As Epoxy has it: one that the app itself may not call
extension Field {
    @available(
        *, unavailable,
        message: "Not for this field")
    override public func addTarget(_ target: Any?, action: Selector, for events: UIControl.Event) { super.addTarget(target, action: action, for: events) }
}

// An initializer like one that UIKit has as a class method
final class Notebook: UITextView { var pages = [1: "one"]; var isOwn = false }
extension Notebook {
    convenience init(usingTextLayoutManager: Bool) { self.init(frame: CGRect(x: 0, y: 0, width: 5, height: 5), textContainer: nil); isOwn = true }
}

// An initializer like one that UIKit has as a class method
final class Notebook: UITextView { var pages = [1: "one"]; var isOwn = false }
extension Notebook {
    convenience init(usingTextLayoutManager: Bool) { self.init(frame: CGRect(x: 0, y: 0, width: 5, height: 5), textContainer: nil); isOwn = true }
}

@main struct Test {
    @MainActor static func main() {
        let base = Base(), below = Below(), other = Other(), all: [UIViewController] = [base, below, other]
        for c in all { c.isHidden = true; precondition(c.view.isHidden && c.isHidden) }
        precondition(base.asked == 11 && below.asked == 11, "\(base.asked) \(below.asked)")
        precondition(all.map(\.label) == ["base, controller", "below, base, controller", "controller"], "\(all.map(\.label))")
        precondition(all.map { $0.greet("x") } == ["hello x", "hello x!", "hello x"])
        let split = Split(), any: UIViewController = split
        precondition(any.label == "split, base, controller" && any.greet("x") == "hello x?" && any.preferredStatusBarStyle == .lightContent)
        precondition(!any.shouldPerformSegue(withIdentifier: "a", sender: nil) && other.shouldPerformSegue(withIdentifier: "a", sender: nil))
        let field = Field(), typing = Typing(); field.delegate = typing
        precondition(field.given == 1 && field.delegate === typing && field.preferredFocusedView === field)
        let helper = Second(), third = Third(), space = Space(), wake = Selector(("awakeFromNib"))
        for o in [helper, third, space] as [NSObject] { o.perform(wake) }
        precondition(helper.woken == 11 && third.woken == 1 && space.woken == 1, "\(helper.woken) \(third.woken) \(space.woken)")
        let someone: UITextFieldDelegate = typing
        precondition(someone.isKind(of: Typing.self) && !someone.isKind(of: Helper.self))
        precondition((Locale(identifier: "en_US") as NSLocale).localizedString(forCountryCode: "BR") == "Brazil")
        precondition(UIInterpolatingMotionEffect(keyPath: "center.x", type: .tiltAlongVerticalAxis).type == UIInterpolatingMotionEffect.EffectType.tiltAlongVerticalAxis)
        let notes = Notebook(usingTextLayoutManager: false); precondition(notes.isOwn && notes.pages[1] == "one" && notes.frame.width == 5)
        print("extension-overrides: all passed")
    }
}

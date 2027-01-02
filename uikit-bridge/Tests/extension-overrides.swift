import PencilKit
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
// Belongs to the main actor, but its description to none
@MainActor final class Driver: NSObject {}
extension Driver { override public var debugDescription: String { "driver" } }
// These stand in an extension themselves
extension Split {
    override var label: String { "split, " + super.label }
    override func greet(_ name: String) -> String { super.greet(name) + "?" }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override func shouldPerformSegue(withIdentifier _: String, sender _: Any?) -> Bool { false }
}

// An initializer like one that UIKit has as a class method
final class Notebook: UITextView { var pages = [1: "one"]; var isOwn = false }
extension Notebook {
    convenience init(usingTextLayoutManager: Bool) { self.init(frame: CGRect(x: 0, y: 0, width: 5, height: 5), textContainer: nil); isOwn = true }
}

// With points and sizes: a larger area for touches, as many apps have it, and sizes that come back
extension UISwitch {
    override open func point(inside point: CGPoint, with event: UIEvent?) -> Bool { bounds.insetBy(dx: -20, dy: -20).contains(point) || super.point(inside: point, with: event) }
    override open func sizeThatFits(_ size: CGSize) -> CGSize { let own = super.sizeThatFits(size); return CGSize(width: own.width + 1000, height: size.height) }
}
extension UIProgressView {
    override open func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { point.x == 7 && point.y == 9 ? self : nil }
}
extension PKCanvasView { override open func point(inside point: CGPoint, with event: UIEvent?) -> Bool { point.x > 5 && super.point(inside: point, with: event) } }

final class Page: UIView {}
// What a library adds to its own class with `open`, for classes of other modules. A generic subclass shows that the class itself has these.
open class Shelf: UIViewController { var log: [String] = [] }
extension Shelf {
    @objc open func arrange(_ things: [String], by _: Int = 2) -> Int { log += things; return things.count }
    @objc open var name: String { get { log.first ?? "none" } set { log.insert(newValue, at: 0) } }
}
extension Shelf: UITableViewDataSource {
    open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { arrange(["a", "b"]) }
    open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { UITableViewCell() }
}
class Sorted<T>: Shelf {
    override func arrange(_ things: [String], by step: Int = 3) -> Int { super.arrange(things.sorted(), by: step) + 10 }
    override var name: String { get { "sorted " + super.name } set { super.name = newValue + "!" } }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { let c = super.tableView(tableView, cellForRowAt: indexPath); c.tag = 7; return c }
}

// The same for class members and for methods that throw
struct Refused: Error {}
extension UIView {
    @objc open class var kinds: [String: Int] { ["view": 1] }
    @objc open class func make(_ title: String) throws -> UIView { if title.isEmpty { throw Refused() }; return self.init() }
    @objc open class func sized(_ r: CGRect) -> UIView { self.init(frame: r) }
    @objc open func fill(_ n: Int) throws -> Int { if n < 0 { throw Refused() }; return n }
}
class Panel: UIView {
    override class var kinds: [String: Int] { var k = super.kinds; k["panel"] = 2; return k }
    override func fill(_ n: Int) throws -> Int { try super.fill(n) + 1 }
}
final class SmallPanel: Panel { override class func make(_ title: String) throws -> UIView { let v = try super.make(title); v.tag = 9; return v } }
extension UILabel {
    override open class var kinds: [String: Int] { var k = super.kinds; k["label"] = 3; return k }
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
        let kinds: [UIView.Type] = [UIView.self, Panel.self, SmallPanel.self, UILabel.self, UIButton.self]
        precondition(kinds.map { $0.kinds.count } == [1, 2, 2, 2, 1], "\(kinds.map { $0.kinds })")
        precondition((try? kinds[2].make("a"))?.tag == 9 && (try? kinds[2].make("")) == nil && type(of: try! kinds[3].make("a")) == UILabel.self)
        precondition((try? (Panel() as UIView).fill(1)) == 2 && (try? (Panel() as UIView).fill(-1)) == nil)
        let sized = kinds[1].sized(CGRect(x: 1, y: 2, width: 3, height: 4))
        precondition(type(of: sized) == Panel.self && sized.frame.width == 3)
        let field = Field(), typing = Typing(); field.delegate = typing
        precondition(field.given == 1 && field.delegate === typing && field.preferredFocusedView === field)
        let helper = Second(), third = Third(), space = Space(), wake = Selector(("awakeFromNib"))
        for o in [helper, third, space] as [NSObject] { o.perform(wake) }
        precondition(helper.woken == 11 && third.woken == 1 && space.woken == 1, "\(helper.woken) \(third.woken) \(space.woken)")
        let toggle: UIView = UISwitch(), bar: UIView = UIProgressView(frame: CGRect(x: 0, y: 0, width: 50, height: 50)), canvas: UIView = PKCanvasView(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        precondition(toggle.point(inside: CGPoint(x: -19, y: -3), with: nil) && !toggle.point(inside: CGPoint(x: -21, y: 0), with: nil))
        let fits = toggle.sizeThatFits(CGSize(width: 1, height: 77)); precondition(fits.width > 1000 && fits.width < 1100 && fits.height == 77, "\(fits)")
        precondition(bar.hitTest(CGPoint(x: 7, y: 9), with: nil) === bar && bar.hitTest(CGPoint(x: 9, y: 7), with: nil) == nil)
        let page = Page(frame: CGRect(x: 0, y: 0, width: 100, height: 100)); page.addSubview(canvas)  // as touches ask it: canvas is a class written in Swift
        precondition(page.hitTest(CGPoint(x: 2, y: 2), with: nil) === page && page.hitTest(CGPoint(x: 9, y: 2), with: nil) !== page && page.hitTest(CGPoint(x: 90, y: 2), with: nil) === page)
        let someone: UITextFieldDelegate = typing
        precondition(someone.isKind(of: Typing.self) && !someone.isKind(of: Helper.self))
        precondition((Locale(identifier: "en_US") as NSLocale).localizedString(forCountryCode: "BR") == "Brazil")
        precondition(UIInterpolatingMotionEffect(keyPath: "center.x", type: .tiltAlongVerticalAxis).type == UIInterpolatingMotionEffect.EffectType.tiltAlongVerticalAxis)
        let notes = Notebook(usingTextLayoutManager: false); precondition(notes.isOwn && notes.pages[1] == "one" && notes.frame.width == 5)
        let shelf = Shelf(), sorted = Sorted<Int>(), table = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
        precondition(shelf.arrange(["b", "a"]) == 2 && (sorted as Shelf).arrange(["b", "a"]) == 12 && sorted.log == ["a", "b"])
        (sorted as Shelf).name = "x"; precondition((sorted as Shelf).name == "sorted x!")
        table.dataSource = sorted; table.reloadData(); table.layoutIfNeeded()
        precondition(table.numberOfRows(inSection: 0) == 12 && table.cellForRow(at: IndexPath(row: 0, section: 0))?.tag == 7)
        let values: [String: Any] = ["done": NSNumber(value: true)]
        precondition(((values["done"] as AnyObject).boolValue)! && (values["done"] as AnyObject).boolValue)
        precondition(Driver().debugDescription == "driver" && (Driver() as NSObject).debugDescription == "driver")
        print("extension-overrides: all passed")
    }
}

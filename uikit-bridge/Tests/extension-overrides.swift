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

// An @objc protocol makes a method Objective-C's without a word at the method. Some of its members stand inside #if.
@objc protocol Waving {
    func wave() -> Int
    #if !os(macOS)
    @objc optional func bow(_ depth: Int) -> Int
    #endif
}
class Guest: NSObject {}
extension Guest: Waving { func wave() -> Int { 1 } }
final class Dancer: Guest {
    override func wave() -> Int { super.wave() + 10 }
}
final class Butler: NSObject, Waving {
    func wave() -> Int { 5 }
    func bow(_ depth: Int) -> Int { depth * 2 }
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
        let someone: UITextFieldDelegate = typing
        precondition(someone.isKind(of: Typing.self) && !someone.isKind(of: Helper.self))
        precondition((Locale(identifier: "en_US") as NSLocale).localizedString(forCountryCode: "BR") == "Brazil")
        precondition(UIInterpolatingMotionEffect(keyPath: "center.x", type: .tiltAlongVerticalAxis).type == UIInterpolatingMotionEffect.EffectType.tiltAlongVerticalAxis)
        let shelf = Shelf(), sorted = Sorted<Int>(), table = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
        precondition(shelf.arrange(["b", "a"]) == 2 && (sorted as Shelf).arrange(["b", "a"]) == 12 && sorted.log == ["a", "b"])
        (sorted as Shelf).name = "x"; precondition((sorted as Shelf).name == "sorted x!")
        table.dataSource = sorted; table.reloadData(); table.layoutIfNeeded()
        precondition(table.numberOfRows(inSection: 0) == 12 && table.cellForRow(at: IndexPath(row: 0, section: 0))?.tag == 7)
        let values: [String: Any] = ["done": NSNumber(value: true)]
        precondition(((values["done"] as AnyObject).boolValue)! && (values["done"] as AnyObject).boolValue)
        precondition(Driver().debugDescription == "driver" && (Driver() as NSObject).debugDescription == "driver")
        let guests: [Waving] = [Guest(), Dancer(), Butler()]
        precondition(guests.map { $0.wave() } == [1, 11, 5] && guests.map { $0.bow?(3) } == [nil, nil, 6], "\(guests.map { $0.wave() })")
        // A dictionary sets an entry by its name, and removes it for nil
        let entries = NSMutableDictionary(); (entries as NSObject).setValue("red", forKey: "color"); (entries as NSObject).setValue(2, forKey: "size"); (entries as NSObject).setValue(nil, forKey: "size")
        precondition(entries["color"] as? String == "red" && entries.count == 1, "\(entries)")
        print("extension-overrides: all passed")
    }
}

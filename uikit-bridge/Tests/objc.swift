import FoundationAdditions
import SwiftUI
import UIKit

// What Objective-C allows and Swift on Linux doesn't: optional methods, overrides in extensions, methods found by name
@objc(TaskWatcher) public protocol Watcher {
    @objc optional func started(_ t: Work)
    @objc(work:finishedWith:)
    optional func work(_ t: Work, finishedWith result: Int) -> Bool
    @objc optional func name(of t: Work) -> String
    @objc optional func other(_ t: Work) -> Work
    @objc optional var limit: Int { get }
    func needed()
    @available(*, unavailable, message: "old")
    @objc optional func gone()
}
public class Work: NSObject {
    weak var delegate: Watcher?
    var log: [String] = []
    var onDone: (() -> Void)?
    func run() {
        delegate?.started?(self)
        log.append("\(delegate?.work?(self, finishedWith: 3) as Bool?)")
        if let n = delegate?.name?(of: self).uppercased() { log.append(n) } else { log.append("no name") }
        log.append(delegate?.other?(self) == nil ? "no other" : "other")
        log.append("\(delegate?.limit ?? -1)")
        onDone?()
    }
}
final class Full: NSObject, Watcher {
    func started(_ t: Work) { t.log.append("started") }
    func work(_ t: Work, finishedWith result: Int) -> Bool { result == 4 }
    func name(of t: Work) -> String { "full" }
    func other(_ t: Work) -> Work { t }
    var limit: Int { 7 }
    func needed() {}
}
final class Empty: NSObject, Watcher { func needed() {} }

// A private class in a generic type stays private: its initializer takes another private type
struct Pipe<Value> {
    final class Stage<Next> {
        private typealias Made = (Value) -> Next
        private final class Inner: NSObject { let made: Made; init(made: @escaping Made) { self.made = made } }
        private final class Other<T>: NSObject { let made: Made; init(made: @escaping Made) { self.made = made } }
        func run(_ v: Value, _ f: @escaping (Value) -> Next) -> [Next] { [Inner(made: f).made(v), Other<Int>(made: f).made(v)] }
    }
}

class Card: UIView { let id = 4 }
extension Card {
    override var description: String { "card \(id) " + (super.description.isEmpty ? "" : "ok") }
    override func isEqual(_ object: Any?) -> Bool { (object as? Card)?.id == id }
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { point.x > 5 ? nil : super.hitTest(point, with: event) }
    override var intrinsicContentSize: CGSize { CGSize(width: 9, height: 9) }
    override class var layerClass: AnyClass { CAGradientLayer.self }
}
final class Ace: Card {}
extension Ace {
    override func isEqual(_ object: Any?) -> Bool { object is Ace }
#if canImport(AppKit) && !targetEnvironment(macCatalyst)
    override func touchesBegan(with event: NSEvent) {}
#endif
}
#if canImport(AppKit) && !targetEnvironment(macCatalyst)
extension Ace { override func touchesEnded(with event: NSEvent) {} }
#endif
// A method in an extension that a subclass replaces, with a parameter that has no name
class Bar: UIView {}
extension Bar { @objc func send(_: Int, with _: String) -> String { "bar" } }
class Loud: Bar { override func send(_ n: Int, with text: String) -> String { "\(text) \(n)" } }
// Extensions that watch what the class above has
class Drawn: CAShapeLayer { var seen: [String] = [] }
extension Drawn {
    override var lineWidth: CGFloat { didSet { seen.append("\(oldValue) to \(lineWidth)") } }
    override var lineDashPhase: CGFloat {
        willSet(new) { seen.append("will \(new)") }
        didSet { seen.append("did") }
    }
}
final class Batch: UIViewController {
    var rows = 1
    let table = UITableView()
    func add() { table.performBatchUpdates({ rows += 1; table.reloadData() }, completion: nil) }
}
// Formatters that read text their own way
class Cents: NumberFormatter {
    override func getObjectValue(_ obj: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for string: String, range rangep: UnsafeMutablePointer<NSRange>?) throws { obj?.pointee = NSNumber(value: (Double(string) ?? 0) / 100) }
}
class Comma: NumberFormatter {
    override func getObjectValue(_ obj: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for string: String, errorDescription error: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool {
        if string == "half" { obj?.pointee = NSNumber(value: 0.5); return true }
        return super.getObjectValue(obj, for: string, errorDescription: error)
    }
}
final class Heading: UITableViewHeaderFooterView {}
final class ProgressLayer: CALayer { var progress = 0.5 }
struct Dish { var price = 1, isHot = false }
func cheapAndHot(_ cheap: Predicate<Dish>, _ hot: Predicate<Dish>) -> Predicate<Dish> {
    #Predicate<Dish> { dish in
        cheap.evaluate(dish)
            && (hot.evaluate(dish) || dish.price == 0) // free ones may be cold
    }
}
class Yes: Formatter {
    override func string(for obj: Any?) -> String? { obj as? Bool == true ? "yes" : "no" }
    override func getObjectValue(_ obj: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for string: String, errorDescription error: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { obj?.pointee = NSNumber(value: string == "yes"); return !string.isEmpty }
}
// The same in an extension, as phone number libraries do
class No: Formatter {}
extension No {
    override func string(for obj: Any?) -> String? { obj as? Bool == true ? "no" : "yes" }
    override open func getObjectValue(_ obj: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for string: String, errorDescription error: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { obj?.pointee = NSNumber(value: string == "no"); return !string.isEmpty }
    override func isPartialStringValid(_ partialString: String, newEditingString new: AutoreleasingUnsafeMutablePointer<NSString?>?, errorDescription error: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { partialString.count < 3 }
}
// Prepared for a container, as chart libraries do
class Slice: UIAccessibilityElement {
    weak var chart: UIView?
    override init(accessibilityContainer container: Any) { chart = container as? UIView; super.init(accessibilityContainer: container) }
}
public class Info: NSObject {}
public extension Info { override var debugDescription: String { "info!" } }

extension NSError.UserInfoKey { static let reason: NSError.UserInfoKey = "reason" }
#if NEVER_SET
class Gone: NSObject { @objc func a() {} }
#endif
class Partly: NSObject {
#if NEVER_SET
    @objc func a() {}
#else
    @objc func b() {}
#endif
}
class Fake: NSObject { @objc static func level() -> Int { 5 }; @objc func ping() { pings += 1 }; var pings = 0 }
final class Sheet: NSObject, UIAdaptivePresentationControllerDelegate {}
final class Firm: NSObject, UIAdaptivePresentationControllerDelegate { func presentationControllerShouldDismiss(_ p: UIPresentationController) -> Bool { false } }

final class Chain: NSObject {
    var place = 0
    @objc func next() -> Chain { let c = Chain(); c.place = place + 1; return c }
}
@main struct Test {
    @MainActor static func main() {
        func check(_ a: some Equatable, _ b: some Equatable, line: Int = #line) { if "\(a)" != "\(b)" { print("line \(line): \(a), not \(b)"); exit(1) } }
        let w = Work(), full = Full(), empty = Empty()
        w.delegate = full; w.run()
        check(w.log, ["started", "Optional(false)", "FULL", "other", "7"])
        w.log = []; w.delegate = empty; w.run()
        check(w.log, ["nil", "no name", "no other", "-1"])

        let c = Card(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
        check(c.description, "card 4 ok"); check(c as NSObject == Card() as NSObject, true)
        let box = UIView(frame: c.frame); box.addSubview(c)
        check(box.hitTest(CGPoint(x: 2, y: 2), with: nil) === c, true); check(box.hitTest(CGPoint(x: 12, y: 2), with: nil) === box, true)
        check(c.sizeThatFits(.zero).width >= 0, true); check(c.layer is CAGradientLayer, true); check(Info().debugDescription, "info!")

        let sheet = UIPresentationController(presentedViewController: UIViewController(), presenting: nil)
        var d: (any UIAdaptivePresentationControllerDelegate)? = Sheet()
        check(d?.presentationControllerShouldDismiss?(sheet) == nil, true)
        d = Firm(); check(d?.presentationControllerShouldDismiss?(sheet) == false, true)

        let kind: AnyClass = Fake.self
        check(kind.level(), 5)
        let number = ["a": 2.5 as Any]["a"] as? AnyObject
        check(number?.doubleValue ?? 0, 2.5)
        let f = Fake(), s = NSSelectorFromString("ping")
        typealias Call = @convention(c) (AnyObject, Selector) -> Void
        let imp: IMP! = f.method(for: s); unsafeBitCast(imp, to: Call.self)(f, s); check(f.pings, 1)
        // Keys of errors, with Apple's casts from NSString
        let info: [NSError.UserInfoKey: Any] = [.reason: "why"]
        check((info as [String: Any])[NSError.UserInfoKey.reason as String] as? String ?? "", "why")
        func make<R: NSError>() -> R { return .init(domain: "d", code: 3, userInfo: nil) }
        check((make() as NSError).code, 3)
        check(ProcessInfo().processName.isEmpty, false)
        if let started = w.delegate?.started { started(w) } else { check(1, 2) }
        check([Bar().send(1, with: "a"), (Loud() as Bar).send(2, with: "b")], ["bar", "b 2"])
        let drawn = Drawn(); drawn.lineWidth = 3; drawn.lineDashPhase = 2; check(drawn.seen, ["1.0 to 3.0", "will 2.0", "did"])
        check(UIWindow().bounds.size, UIScreen.main.bounds.size)
        check([class_getInstanceMethod(Bar.self, #selector(Bar.send(_:with:))) != nil, class_getInstanceMethod(Bar.self, NSSelectorFromString("other")) != nil], [true, false])
        let moved = CALayer(); moved.setValue(CGPoint(x: 1, y: 0), forKeyPath: "anchorPoint"); moved.setValue(NSValue(cgPoint: CGPoint(x: 5, y: 6)), forKey: "position")
        check([moved.anchorPoint, moved.position], [CGPoint(x: 1, y: 0), CGPoint(x: 5, y: 6)])
        let grow = CABasicAnimation(keyPath: "bounds"); grow.fromValue = CGRect(x: 0, y: 0, width: 3, height: 4); grow.toValue = NSValue(cgRect: .zero)
        check([(grow.fromValue as? CGRect)!, (grow.toValue as? NSValue)!.cgRectValue], [CGRect(x: 0, y: 0, width: 3, height: 4), .zero])
        let batch = Batch(); batch.add(); check(batch.rows, 2)
        for url in Bundle.main.urls(forResourcesWithExtension: "none", subdirectory: "no") ?? [] { check(url.isFileURL, true) }
        check(Card().isEqual(Ace()), true); check(Ace().isEqual(Card()), false)
        check((Cents() as Formatter as? any FoundationAdditions._TextReading)?._read("250") as? Double ?? 0, 2.5)
        let table = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        table.register(Heading.self, forHeaderFooterViewReuseIdentifier: "h")
        check(table.dequeueReusableHeaderFooterView(withIdentifier: "h") is Heading, true)
        check(class_getInstanceMethod(UIView.self, #selector(UIView.layoutSubviews)) != nil, true); check(class_getInstanceMethod(UIView.self, Selector("noSuchThing")) == nil, true)
        check(ProgressLayer().presentation()?.progress ?? 0, 0.5)
        check(Comma()._read("half") as? Double ?? 0, 0.5); check(Comma()._read("12") as? Int ?? 0, 12); check(Comma()._read("x") == nil, true)
        let good = cheapAndHot(#Predicate { $0.price < 5 }, #Predicate { $0.isHot })
        check([Dish(price: 1, isHot: true), Dish(price: 9, isHot: true), Dish(price: 1), Dish(price: 0)].map { (try? good.evaluate($0)) == true }, [true, false, false, true])
        check((Yes() as Formatter as? any FoundationAdditions._TextReading)?._read("yes") as? Bool ?? false, true); check(Yes()._read("") == nil, true)
        check((No() as Formatter as? any FoundationAdditions._TextReading)?._read("no") as? Bool ?? false, true); check((No() as Formatter).string(for: true) ?? "", "no")
        let card = Card(); check(Slice(accessibilityContainer: card).chart === card, true)
        let still = CALayer(); still.actions = ["position": NSNull()]; check(still.actions?["position"] is NSNull, true)
        check(CATransform3DIsIdentity(CATransform3D(m11: 1, m12: 0, m13: 0, m14: 0, m21: 0, m22: 1, m23: 0, m24: 0, m31: 0, m32: 0, m33: 1, m34: 0, m41: 0, m42: 0, m43: 0, m44: 1)), true)
        check(Pipe<Int>.Stage<String>().run(4) { "\($0)" }, ["4", "4"])
        // Work on a thread of its own, from a class of the main actor
        let page = Loader(); page.go(); for _ in 0..<100 where page.log.count < 2 { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
        check(page.log, ["background", "main 7"])
        let reader = Reader(), activities = ActivityDelegate(), activity = NSUserActivity(activityType: "reading"); activities.screen = reader; reader.userActivity = activity
        activities.restore(activity) { $0?.forEach { $0.restoreUserActivityState(activity) } }
        check(reader.restored + (reader.userActivity?.activityType ?? ""), "readingreading")
        check(NSNumber(value: 1) < NSNumber(value: 2), true)
        // Overrides in extensions of UIKit's own classes
        let nav = UINavigationController(rootViewController: UIViewController()); extended = []
        nav.viewWillLayoutSubviews(); nav.viewWillAppear(true)
        check(extended, ["layout", "appear true"])
        check(nav.preferredStatusBarStyle == .lightContent, true)
        final class Own: UINavigationController { override func viewWillLayoutSubviews() { super.viewWillLayoutSubviews(); extended.append("own") } }
        extended = []; Own().viewWillLayoutSubviews(); check(extended, ["layout", "own"])
        let rule = UIView().widthAnchor.constraint(equalToConstant: 4); check(rule.description.hasPrefix("rule 4.0 <"), true)
        check([UIImageView().preloads(2), Animated().preloads(2), (Animated() as UIImageView).preloads(3)], ["all 2", "none, not all 2", "none, not all 3"])
        check(UIApplication.responds(to: NSSelectorFromString("sharedApplication")), true)
        check(UIApplication.responds(to: NSSelectorFromString("noSuchThing")), false)
        check((UIDevice.perform(NSSelectorFromString("currentDevice"))?.takeUnretainedValue() as? UIDevice) == UIDevice.current, true)
        let first: any NSObjectProtocol = Chain()
        check((first.perform(NSSelectorFromString("next"))?.takeUnretainedValue().perform(NSSelectorFromString("next"))?.takeUnretainedValue() as? Chain)?.place ?? 0, 2)
        let any: AnyObject = Animated(); check(type(of: any).description(), "test.Animated")
        print("objc: passed")
    }
}
class Loader: UIViewController {
    nonisolated(unsafe) var log: [String] = []
    func go() { performSelector(inBackground: #selector(load), with: nil) }
    @objc func load() { log.append(Thread.isMainThread ? "main" : "background"); performSelector(onMainThread: #selector(show(_:)), with: 7, waitUntilDone: false) }
    @objc func show(_ n: NSNumber) { log.append((Thread.isMainThread ? "main " : "background ") + "\(n)") }
}

// Activities: the names an app delegate and a screen use
final class Reader: UIViewController {
    var restored = ""
    override func restoreUserActivityState(_ activity: NSUserActivity) { super.restoreUserActivityState(activity); restored = activity.activityType }
}
class ActivityDelegate: UIResponder, UIApplicationDelegate {
    var screen: Reader?
    func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        restore(userActivity, restorationHandler); return true
    }
    func restore(_ activity: NSUserActivity, _ handler: ([UIUserActivityRestoring]?) -> Void) { handler(screen.map { [$0] }) }
}
// SwiftyJSON's comparison of numbers, next to Foundation's own
func < (lhs: NSNumber, rhs: NSNumber) -> Bool { lhs.compare(rhs) == .orderedAscending }

@MainActor var extended: [String] = []
extension UINavigationController {
    open override func viewWillLayoutSubviews() { super.viewWillLayoutSubviews(); extended.append("layout") }
    open override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); extended.append("appear \(animated)") }
    open override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
}
extension NSLayoutConstraint { override open var description: String { "rule \(constant) " + super.description } }
extension UIImageView { @objc func preloads(_ n: Int) -> String { "all \(n)" } }
class Animated: UIImageView { override func preloads(_ n: Int) -> String { "none, not " + super.preloads(n) } }

// Weak references to UIKit's own objects: they live as long as anything holds the object, on either side.
import UIKit

final class Page: UIViewController {
    weak var label: UILabel!, height: NSLayoutConstraint!, line: CAShapeLayer!, tap: UITapGestureRecognizer!, item: UIBarButtonItem!
    var tapped = 0
    override func viewDidLoad() {
        super.viewDidLoad()
        let l = UILabel(); l.text = "still here"; view.addSubview(l); label = l
        height = l.heightAnchor.constraint(equalToConstant: 20); height?.isActive = true
        let c = l.heightAnchor.constraint(equalToConstant: 30); c.priority = .defaultLow; c.isActive = true; height = c
        let s = CAShapeLayer(); view.layer.addSublayer(s); line = s
        let t = UITapGestureRecognizer(); view.addGestureRecognizer(t); tap = t
        let i = UIBarButtonItem(title: "x", style: .plain, target: nil, action: nil); navigationItem.rightBarButtonItem = i; item = i
        let b = UIButton(type: .system)
        b.addAction(UIAction { [unowned b, weak self] _ in b.setTitle("done", for: .normal); self?.tapped += 1 }, for: .primaryActionTriggered)
        view.addSubview(b)
    }
}
final class Tracker: UIButton {
    static var alive = 0
    var note = [1]
    override init(frame: CGRect) { super.init(frame: frame); Tracker.alive += 1 }
    required init?(coder: NSCoder) { fatalError() }
    deinit { Tracker.alive -= 1 }
}
@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        weak var seen: UILabel?, page: Page?, row: UILabel?, made: UILabel?
        autoreleasepool {
            let p = Page()
            p.loadViewIfNeeded()
            check("label", p.label?.text == "still here")
            check("constraint", p.height?.constant == 30)
            check("layer", p.line != nil && p.line?.superlayer === p.view.layer)
            check("gesture", p.tap != nil && p.tap?.view === p.view)
            check("bar item", p.item?.title == "x")
            let b = p.view.subviews.compactMap { $0 as? UIButton }.first!
            b.sendActions(for: .primaryActionTriggered)
            check("unowned button in its own action", p.tapped == 1 && b.title(for: .normal) == "done")
            check("class", type(of: b) == UIButton.self && p.label.isKind(of: UILabel.self) && "\(p.label!)".contains("UILabel") && !"\(p.label!)".contains("Shared"))
            seen = p.label; page = p
            // One that Objective-C made
            let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
            row = cell.textLabel; cell.textLabel?.text = "row"
            check("made by UIKit", row?.text == "row")
            withExtendedLifetime(cell) {}
        }
        // UIKit's own weak references: a view knows its controller, until the controller goes away
        func viewOf(_ c: UIViewController) -> UIView { let v = c.view!; check("next responder", v.next === c); return v }
        let (plain, own) = autoreleasepool { (viewOf(UIViewController()), viewOf(Page())) }
        plain.backgroundColor = .red; own.backgroundColor = .red
        check("controller gone", plain.next == nil && own.next == nil)
        // UIKit gave the button its label before Swift saw it. The label must stay, and the button must still go away.
        weak var button: UIView?
        autoreleasepool {
            let bar = UINavigationBar(frame: CGRect(x: 0, y: 0, width: 320, height: 44)), item = UINavigationItem()
            item.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: nil, action: nil)
            bar.items = [item]; bar.layoutIfNeeded()
            func find(_ v: UIView) -> UIView? { v is UIControl ? v : v.subviews.lazy.compactMap(find).first }
            button = find(bar)
            check("keeps its accessibility label", button?.accessibilityLabel == "Done" && button?.superview != nil)
            withExtendedLifetime(bar) {}
        }
        check("bar button freed", button == nil)
        let shown = UIView()
        weak var inside: UIView?
        autoreleasepool { let v = UIView(); shown.addSubview(v); inside = v }
        check("held by its superview", inside?.superview === shown)
        autoreleasepool { inside?.removeFromSuperview() }
        check("gone once removed", inside == nil && shown.subviews.isEmpty)
        autoreleasepool { let l = UILabel(); made = l; check("alive", made != nil); withExtendedLifetime(l) {} }
        // The factory method hands out an object that a pool releases later. The app's half must outlive that.
        var tracker: Tracker? = Tracker(frame: .zero)
        autoreleasepool { tracker = Tracker(type: .system); shown.addSubview(tracker!) }
        check("made by a factory method", Tracker.alive == 1 && tracker?.note == [1] && tracker?.superview === shown)
        autoreleasepool { tracker?.removeFromSuperview() }
        check("still held", Tracker.alive == 1)
        autoreleasepool { tracker = nil }
        check("then freed", Tracker.alive == 0)
        check("all freed", seen == nil && page == nil && row == nil && made == nil)
        print(failed == 0 ? "weak: all passed" : "\(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}

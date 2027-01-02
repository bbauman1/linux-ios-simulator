import UIKit
// Objects made from classes that are held in variables, lists and parameters.
class Base: UIViewController { var n = 5; override func viewDidLoad() { super.viewDidLoad(); title = "\(type(of: self)) \(n)" } }
class Page: Base { var m = "x"; override func viewDidLoad() { super.viewDidLoad(); title! += m } }
class Named: UIView {
    var k = 7
    override init(frame: CGRect) { super.init(frame: frame); k += 1 }
    required init?(coder: NSCoder) { fatalError() }
}
final class Grid: UICollectionView {
    var k = 1
    override init(frame: CGRect, collectionViewLayout layout: UICollectionViewLayout) { super.init(frame: frame, collectionViewLayout: layout); k = 2 }
    required init?(coder: NSCoder) { fatalError() }
}
final class Rows: UITableView { var k = 3 }
// As a library for iOS and the Mac has it.
#if canImport(UIKit)
open class BothView: UIView { var both: CALayer? { layer } }
#else
open class BothView: NSView { private let role = 3 }
#endif
class Chart: BothView { override var intrinsicContentSize: CGSize { CGSize(width: 5, height: 6) } }
struct Item { let `class`: AnyClass }
func generic<T: UIView>(_ t: T.Type) -> T { t.init() }
@MainActor func plain(_ t: UIView.Type) -> UIView { t.init() }
@main struct Test {
    @MainActor static func main() {
        var bad = 0
        func check(_ ok: Bool, _ what: String) { if !ok { print("FAILED: \(what)"); bad += 1 } }
        let item = Item(class: Page.self)
        let c = item.class as! UIViewController.Type
        let v = c.init()
        v.loadViewIfNeeded()
        check(v is Page && v.title == "Page 5x", "a cast class: \(type(of: v)) \(v.title ?? "")")
        if let o = item.class as? UIViewController.Type { check(o.init() is Page, "a class cast in a condition") }
        check((item.class as! UIViewController.Type).init() is Page, "a cast in place")
        let u: UIView.Type = Named.self
        check((u.init() as? Named)?.k == 8, "a typed variable")
        let f = u.init(frame: CGRect(x: 1, y: 2, width: 3, height: 4))
        check((f as? Named)?.k == 8 && f.frame == CGRect(x: 1, y: 2, width: 3, height: 4), "with a frame: \(f.frame)")
        let layout = UICollectionViewFlowLayout(), any: AnyClass = Grid.self
        if let type = any as? UICollectionView.Type {
            let g = type.init(frame: f.frame, collectionViewLayout: layout)
            check((g as? Grid)?.k == 2 && g.frame == f.frame && g.collectionViewLayout === layout, "a collection view with its layout: \(g.frame)")
        }
        let table: UITableView.Type = Rows.self, rows = table.init(frame: .zero, style: .insetGrouped)
        check((rows as? Rows)?.k == 3 && rows.style == .insetGrouped, "a table with its style")
        check(UICollectionView.init(frame: .zero, collectionViewLayout: layout).collectionViewLayout === layout, "a class by its name")
        let all: [UIView.Type] = [UILabel.self, Named.self]
        check(all[1].init() is Named && all[0].init() is UILabel, "a list")
        check(plain(Named.self) is Named && plain(UILabel.self) is UILabel, "a parameter")
        check(generic(Named.self).k == 8, "a generic parameter")
        let chart = UIStackView(arrangedSubviews: [Chart()])
        check(chart.systemLayoutSizeFitting(.zero) == CGSize(width: 5, height: 6), "UIKit asks a class whose base class is declared twice: \(chart.systemLayoutSizeFitting(.zero))")
        let centred = NSParagraphStyle.default.mutableCopy() as? NSMutableParagraphStyle
        centred?.alignment = .center
        check(centred?.alignment == .center && NSParagraphStyle.default.alignment == .natural, "a paragraph style's mutable copy can be changed")
        check((centred?.mutableCopy() as? NSMutableParagraphStyle)?.alignment == .center && (centred?.copy() as? NSParagraphStyle)?.alignment == .center, "copies of a copy")
        check(UIView().subviews.isEmpty, "a plain view")
        print(bad == 0 ? "all fine" : "\(bad) failed")
        exit(bad == 0 ? 0 : 1)
    }
}

// What BonMot and IBAnimatable do: numbers and methods of an AnyObject, a delegate's window with two marks, and overrides that were missing.
import UIKit

private let fontSelector = NSSelectorFromString("font")
private func font(of item: AnyObject) -> UIFont? {
    if item.responds(to: fontSelector) { return item.perform(fontSelector).takeUnretainedValue() as? UIFont }
    return nil
}
private func duration(_ info: [AnyHashable: Any]?) -> Double { (info?["duration"] as AnyObject).doubleValue ?? 0.5 }

final class Jump: UIStoryboardSegue { override func perform() { identifierSeen = identifier } }
@MainActor private var identifierSeen: String?
/// As R.swift makes them: a segue of a type that is only known to the caller.
@MainActor private func typed<S: UIStoryboardSegue>(_ type: S.Type, _ done: @escaping () -> Void) -> S {
  S(identifier: "made", source: UIViewController(), destination: UIViewController(), performHandler: done)
}
@MainActor private func jump(_ type: UIStoryboardSegue.Type?) -> UIStoryboardSegue? {
    guard let type = type else { return nil }
    return type.init(identifier: "jump", source: UIViewController(), destination: UIViewController())
}

final class Item: UIBarButtonItem { override func prepareForInterfaceBuilder() { super.prepareForInterfaceBuilder() } }
final class Sizes: UIPresentationController {
    var heard = 0
    override func size(forChildContentContainer container: UIContentContainer, withParentContainerSize parentSize: CGSize) -> CGSize { CGSize(width: parentSize.width / 2, height: parentSize.height) }
    override func preferredContentSizeDidChange(forChildContentContainer container: UIContentContainer) { super.preferredContentSizeDidChange(forChildContentContainer: container); heard += 1 }
}
final class Parent: UIViewController {
    var heard = 0
    override func preferredContentSizeDidChange(forChildContentContainer container: UIContentContainer) { super.preferredContentSizeDidChange(forChildContentContainer: container); heard += 1 }
}

/// A form as in Former: classes kept in properties below their use, and a keyboard's numbers.
final class Maker {
    func cell() -> UITableViewCell { cellType.init(style: .value1, reuseIdentifier: "row") }
    func header() -> UITableViewHeaderFooterView { headerType.init(reuseIdentifier: nil) }
    private let cellType: UITableViewCell.Type, headerType: UITableViewHeaderFooterView.Type
    init<C: UITableViewCell, H: UITableViewHeaderFooterView>(_ cell: C.Type, _ header: H.Type) { cellType = cell; headerType = header }
}
final class Cell: UITableViewCell { var seen = ""; override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) { super.init(style: style, reuseIdentifier: reuseIdentifier); seen = "\(style.rawValue)" }; required init?(coder: NSCoder) { fatalError() } }
final class Header: UITableViewHeaderFooterView { var seen = 3 }
@MainActor private func keyboard(_ info: [AnyHashable: Any]) -> (CGRect, Double, Int) {
    let frame = (info["frame"]! as AnyObject).cgRectValue
    let duration = (info["duration"]! as AnyObject).doubleValue!, curve = (info["curve"]! as AnyObject).integerValue!
    return (frame!, duration, curve)
}
final class Sizer: NSObject, UICollectionViewDelegateFlowLayout {
    func collectionView(_ v: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt path: IndexPath) -> CGSize { CGSize(width: 7, height: path.item) }
}

@main final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window?.rootViewController = UIViewController(); window?.makeKeyAndVisible()
        var bad = 0
        func check(_ ok: Bool, _ what: String) { if !ok { bad += 1; print("FAIL", what) } }
        check(duration(["duration": 0.25]) == 0.25 && duration(nil) == 0.5 && duration([:]) == 0.5, "numbers")
        let label = UILabel(); label.font = .systemFont(ofSize: 31)
        check(font(of: label)?.pointSize == 31 && font(of: UIView()) == nil, "perform")
        if let container = application.delegate { check(container.window??.traitCollection != nil, "window") } else { check(false, "delegate") }
        let segue = jump(Jump.self)
        segue?.perform()
        check(segue is Jump && identifierSeen == "jump", "segue")
        var performed = 0
        let own = typed(Jump.self) { performed += 1 }
        typed(UIStoryboardSegue.self) { performed += 1 }.perform()
        check(type(of: own) == Jump.self && own.identifier == "made" && performed == 1, "segue of a generic type")
        Item().prepareForInterfaceBuilder()
        let traits: UIFontDescriptor.SymbolicTraits = [.traitExpanded, .traitCondensed, .traitVertical, .traitUIOptimized, .traitTightLeading, .traitLooseLeading]
        check(traits.rawValue == 0x19860, "traits")
        let page = UIViewController(), sizes = Sizes(presentedViewController: page, presenting: nil)
        check(sizes.size(forChildContentContainer: page, withParentContainerSize: CGSize(width: 10, height: 4)) == CGSize(width: 5, height: 4), "size")
        sizes.preferredContentSizeDidChange(forChildContentContainer: page)
        check(sizes.heard == 1, "presentation")
        let parent = Parent(); parent.addChild(page)
        page.preferredContentSize = CGSize(width: 1, height: 2); page.preferredContentSize = CGSize(width: 1, height: 2)
        check(parent.heard == 1, "parent \(parent.heard)")
        let maker = Maker(Cell.self, Header.self), made = maker.cell()
        check((made as? Cell)?.seen == "1" && made.reuseIdentifier == "row" && (maker.header() as? Header)?.seen == 3, "made by class")
        check(keyboard(["frame": NSValue(cgRect: CGRect(x: 1, y: 2, width: 3, height: 4)), "duration": 0.25, "curve": 7]) == (CGRect(x: 1, y: 2, width: 3, height: 4), 0.25, 7), "keyboard")
        let grid = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout()), sizer = Sizer(); grid.delegate = sizer
        let delegate: UICollectionViewDelegateFlowLayout = grid.delegate as! UICollectionViewDelegateFlowLayout
        check(delegate.collectionView!(grid, layout: grid.collectionViewLayout, sizeForItemAt: IndexPath(item: 5, section: 0)) == CGSize(width: 7, height: 5), "optional method")
        check([105, 106].allSatisfy { n in UIBarButtonItem.SystemItem(rawValue: n).map { UIBarButtonItem(barButtonSystemItem: $0, target: nil, action: nil).image != nil } == true }, "arrows")
        check(UIView.AnimationCurve(rawValue: 7) != nil && UIView.AnimationCurve(rawValue: 2) == .easeOut && UIView.AnimationCurve(rawValue: 99) == nil, "curve")
        print(bad == 0 ? "all passed" : "\(bad) failed")
        exit(bad == 0 ? 0 : 1)
    }
}

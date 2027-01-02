import SwiftUI
import UIKit

// Names and habits of older UIKit apps: transitions of their own, storyboard-style rows, ignored touches, observed properties,
// and a view that makes its layers in layoutSubviews.
final class Fade: NSObject, UIViewControllerAnimatedTransitioning {
    static var ran = 0
    func transitionDuration(using transitionContext: UIViewControllerContextTransitioning?) -> TimeInterval { 0.1 }
    func animateTransition(using context: UIViewControllerContextTransitioning) {
        guard let to = context.view(forKey: .to), context.viewController(forKey: .from) != nil else { return context.completeTransition(false) }
        Fade.ran += 1
        context.containerView.addSubview(to)
        to.alpha = 0
        UIView.animate(withDuration: transitionDuration(using: context), animations: { to.alpha = 1 }) { _ in context.completeTransition(true) }
    }
}
final class Tiles: UIView {
    static var made = 0
    override func layoutSubviews() {
        super.layoutSubviews()
        layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        for _ in 0..<10 { layer.addSublayer(CALayer()); Tiles.made += 1 }
    }
}
final class Page: UIViewController, UIViewControllerTransitioningDelegate {
    override func didReceiveMemoryWarning() { super.didReceiveMemoryWarning() }
    func animationController(forPresented presented: UIViewController, presenting: UIViewController, source: UIViewController) -> UIViewControllerAnimatedTransitioning? { Fade() }
}
struct Noted: View {
    @MainActor static var last = ""
    var word: String
    var body: some View { Noted.last = word; return Text(word) }
}
final class TallAttributes: UICollectionViewLayoutAttributes {
    var extra: CGFloat = 0
    override func copy(with zone: NSZone?) -> Any { let copy = super.copy(with: zone) as! TallAttributes; copy.extra = extra; return copy }
    override func isEqual(_ object: Any?) -> Bool { (object as? TallAttributes)?.extra == extra && super.isEqual(object) }
}
// Subclasses override a method that an extension of their class declares
@objcMembers class Page0: UIViewController {}
extension Page0 { @objc func words(_ a: String) -> String { "base " + a } }
class Page1: Page0 { override func words(_ a: String) -> String { "1 " + super.words(a) } }
final class Page2: Page1 { override func words(_ a: String) -> String { "2 " + super.words(a) } }

/// Private names that other private names use
final class Choices: UIViewController {
    private enum Section { case main }
    private typealias Source = UITableViewDiffableDataSource<Section, Item>
    private lazy var source = Source(tableView: UITableView()) { _, _, _ in nil }
    private class Item: Hashable { static func == (a: Item, b: Item) -> Bool { a === b }; func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) } }
}

final class OldTouches: UIView {
    var last = CGPoint.zero
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { last = ((touches as NSSet).anyObject()! as AnyObject).location(in: self) }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?, observation: NSKeyValueObservation?, changes = 0
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let page = Page(), tiles = Tiles(frame: CGRect(x: 0, y: 0, width: 50, height: 50)), image = UIImageView()
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = page
        window!.makeKeyAndVisible()
        page.view.addSubview(tiles)
        page.view.addSubview(image)
        observation = image.observe(\.image, options: [.new]) { [unowned self] _, change in if change.newValue is UIImage { changes += 1 } }
        let row = NSIndexPath(row: 3, section: 1), item = NSIndexPath(item: 2, section: 0)
        a.beginIgnoringInteractionEvents()
        let _: (NSCoder) -> UIStackView = { UIStackView(coder: $0) }, _: (NSCoder) -> UIActivityIndicatorView = { UIActivityIndicatorView(coder: $0) }  // These never give nil
        let windows = UIApplication.shared.delegate?.window??.bounds == window!.bounds && UIApplication.shared.delegate!.window!!.isKeyWindow && !a.openURL(URL(string: "nothing-opens-this:x")!)
        let kept = UIApplication.shared.delegate?.window
        guard let twice = UIApplication.shared.delegate?.window, twice?.bounds == kept??.bounds else { fatalError("The delegate's window is optional twice") }
        if let sceneDelegate = UIApplication.shared.connectedScenes.first?.delegate as? UIWindowSceneDelegate, let own = sceneDelegate.window, own?.isHidden == true { fatalError("A scene's window is optional twice too") }
        // Text that shrinks to fit has all its letters: three dots would leave the top right empty.
        let whole = ["245", "196", "30", "12:34"].allSatisfy { text in
            let label = UILabel(); (label.text, label.font, label.adjustsFontSizeToFitWidth, label.minimumScaleFactor) = (text, .boldSystemFont(ofSize: 13), true, 0.5)
            label.sizeToFit(); label.frame.size.width -= 4
            let size = label.bounds.size, format = UIGraphicsImageRendererFormat(); format.scale = 1
            let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in label.drawText(in: label.bounds) }.cgImage!, bytes = image.dataProvider!.data! as Data
            return (0..<image.height * 45 / 100).contains { y in (image.width * 7 / 10..<image.width).contains { x in bytes[bytes.startIndex + y * image.bytesPerRow + x * 4 + 3] > 60 } }
        }
        let small = UIButton(frame: CGRect(x: 0, y: 0, width: 32, height: 32)), round = UIButton(frame: CGRect(x: 0, y: 0, width: 96, height: 96))
        small.setImage(UIGraphicsImageRenderer(size: CGSize(width: 60, height: 60)).image { _ in }, for: .normal); small.layoutIfNeeded()
        round.setTitle("Start Tracking", for: .normal); round.titleLabel?.font = .boldSystemFont(ofSize: 16); round.titleLabel?.numberOfLines = 2; round.layoutIfNeeded()
        let buttons = small.imageView?.frame.size == CGSize(width: 32, height: 32) && (round.titleLabel?.frame.height ?? 0) > 30
        if !buttons { print("buttons: \(String(describing: small.imageView?.frame)) \(String(describing: round.titleLabel?.frame))") }
        if !whole { print("a label that shrinks lost letters") }
        let ignored = a.isIgnoringInteractionEvents && whole && buttons && NSClassFromString("UIStackView") is UIStackView.Type && NSClassFromString("NoSuchView") == nil && windows
        a.endIgnoringInteractionEvents()
        let hosting = UIHostingController(rootView: Text("A"))
        hosting.safeAreaRegions = []
        let noted = UIHostingController(rootView: Noted(word: "first")), inWindow = UIWindow(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        inWindow.rootViewController = noted; inWindow.isHidden = false
        noted._render(seconds: 0); noted.rootView = Noted(word: "second"); noted._render(seconds: 0)
        let atOnce = Noted.last == "second"; inWindow.isHidden = true
        if !atOnce { print("_render showed \(Noted.last)") }
        let tall = TallAttributes(forCellWith: IndexPath(item: 1, section: 0))
        (tall.extra, tall.alpha) = (7, 0.5)
        let twin = tall.copy() as! TallAttributes, plain = UICollectionViewLayoutAttributes(forCellWith: IndexPath(item: 2, section: 0)), second = plain.copy() as! UICollectionViewLayoutAttributes
        second.alpha = 0.2
        let line = UIBezierPath(rect: CGRect(x: 0, y: 0, width: 5, height: 5)), longer = line.copy() as! UIBezierPath
        longer.addLine(to: CGPoint(x: 50, y: 0))
        let copies = twin !== tall && twin.extra == 7 && twin.alpha == 0.5 && twin == tall && plain.alpha == 1 && second.indexPath.item == 2 && line.bounds.width == 5 && longer.bounds.width == 50
        let pages: [Page0] = [Page0(), Page1(), Page2()], words = pages.map { $0.words("x") } == ["base x", "1 base x", "2 1 base x"]
        let whites = [Color(.white), Color(uiColor: .white)], single = Text.LineStyle(nsUnderlineStyle: .single) == .single && Text.LineStyle(nsUnderlineStyle: []) == nil
        let names = atOnce && copies && whites[0] == whites[1] && single && words && row.row == 3 && row.section == 1 && item.item == 2 && ignored && !a.isIgnoringInteractionEvents && hosting._disableSafeArea
            && UIPointerEffect.highlight(UITargetedPreview(view: tiles)) is UIPointerHighlightEffect && RunLoop.Mode.tracking != .default && ([.preferredFramesPerSecond60, .curveEaseIn] as UIView.AnimationOptions).rawValue == 3 << 24 | 1 << 16
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [self] in
            image.image = UIImage(systemName: "star")
            let next = UIViewController()
            next.modalPresentationStyle = .custom
            next.transitioningDelegate = page
            page.present(next, animated: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [self] in
                let ok = names && Fade.ran == 1 && next.view.alpha == 1 && changes == 1 && Tiles.made <= 100
                print(ok ? "old style: all passed" : "old style: FAILED \(names) \(Fade.ran) \(next.view.alpha) \(changes) \(Tiles.made)")
                exit(ok ? 0 : 1)
            }
        }
        return true
    }
}

import CoreText
import UIKit
// Spellings that open source libraries use
final class Swipe: NSObject {}
final class Bubble: CAShapeLayer {
    override init(layer: Any) { super.init(layer: layer) }
    override init() { super.init(); lineWidth = 3 }
    required init?(coder: NSCoder) { super.init(coder: coder) }
}
final class Plain {
    func twice(_ n: Int) -> Int { n * 2 }
    static func other(_ value: Any) -> Bool { let thing = value as AnyObject; return thing is Swipe }
    static func double(_ n: Int) -> Int { let thing = Plain(); return thing.twice(n) }
}
final class Stack: UIStackView {
  let mark: Int
  override init(frame: CGRect) { mark = 1; super.init(frame: frame) }
  required init(coder: NSCoder) { mark = 2; super.init(coder: coder) }
}
final class Notes: UITextView {
  override init(frame: CGRect, textContainer: NSTextContainer?) { super.init(frame: frame, textContainer: textContainer); text = "ready" }
  required init?(coder: NSCoder) { super.init(coder: coder) }
}
final class Card: UIPresentationController {
  override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
    super.viewWillTransition(to: size, with: coordinator)
    coordinator.animate(alongsideTransition: { _ in })
  }
}
final class List: UIView { override func index(ofAccessibilityElement element: Any) -> Int { 5 } }
protocol Labelled: AnyObject { var accessibilityLabel: String? { get set } }
extension Labelled where Self: UINavigationItem { var accessibilityLabel: String? { get { "no" } set {} } }
extension UINavigationItem: Labelled {}
final class Batches: UITableView {
  var ran = 0, asked = 0
  func count() { ran += 1 }
  func now(_ updates: () -> Void) { performBatchUpdates(updates); performBatchUpdates({ count() }); performBatchUpdates(nil); performBatchUpdates({ count() }, completion: { _ in }) }
  override func performBatchUpdates(_ updates: (() -> Void)?, completion: ((Bool) -> Void)? = nil) { asked += 1; super.performBatchUpdates(updates, completion: completion) }
}
final class Owner: NSObject { @objc func stopped() {} }
#if _runtime(_ObjC)  // as Apple's compiler asks for it in an NSHashTable
@objc protocol Watching: AnyObject {}
#else
protocol Watching: AnyObject {}
#endif
final class Watcher: Watching {}
final class Spinner: UIView { var kind = ""; @available(*, unavailable, message: "For Interface Builder") @IBInspectable var kindName: String { get { kind } set { kind = newValue } } }
nonisolated(unsafe) var inks: [String] = []
extension UILabel { @IBInspectable var inkName: String { get { "" } set { inks.append(newValue) } }; @IBInspectable var inkDepth: CGFloat { get { 0 } set { inks.append("\(newValue)") } } }
extension UIView { @objc var partNames: [String] { ["view"] } }
extension UIScrollView { override var partNames: [String] { ["scroll"] } }
extension UITableView { override var partNames: [String] { ["table"] } }
class PartCard: UIView { override var partNames: [String] { super.partNames + ["card"] } }
final class Log: UIScrollView { var moves = 0; override var contentOffset: CGPoint { didSet { moves += 1 } } }
func width(_ font: CTFont) -> CGFloat { CTFontGetSize(font) }
struct Line: Hashable { let text: NSAttributedString }
struct Sized { var font: CTFont; var scale: CGFloat = 1 }
extension UIView { typealias Keep = NSCache<NSString, UIView> }
extension UIView.Keep { static var small: Self { let keep = Self(); keep.countLimit = 3; return keep } }
typealias Face = UIFont
extension UIButton.Configuration { mutating func asOwn() { background.cornerRadius = 14; baseBackgroundColor = .clear; title = "own" } }  // without self
final class Archived: UIView {
  override func encode(with coder: NSCoder) { super.encode(with: coder); coder.encode("tab", forKey: "kind") }
}
@main @MainActor struct Main {
  static var failed = 0
  static func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAILED: \(what)") } }
  static func main() {
    let s = Swipe(); s.accessibilityLabel = "Delete"; s.isAccessibilityElement = true; s.accessibilityTraits = .button
    check(s.accessibilityLabel == "Delete" && s.isAccessibilityElement && s.accessibilityTraits == .button, "accessibility of any object")
    check(Swipe().accessibilityLabel == nil, "other objects")
    let v = UIView(); v.accessibilityLabel = "View"; check(v.accessibilityLabel == "View", "views")
    check(Stack(frame: .zero).mark == 1 && Notes(frame: .zero).text == "ready" && Notes().text == "ready", "initializers")
    let l = CALayer(); l.setValue(2, forKeyPath: "transform.scale"); check(l.transform.m11 == 2 && (l.value(forKeyPath: "transform.scale") as? NSNumber)?.doubleValue == 2, "key paths"); l.minificationFilterBias = 1
    UIView.beginAnimations("a", context: nil); UIView.setAnimationDuration(0.3); UIView.setAnimationCurve(.easeIn); UIView.setAnimationDelay(0); UIView.setAnimationRepeatCount(1)
    UIView.setAnimationDelegate(Owner()); UIView.setAnimationDidStop(#selector(Owner.stopped)); UIView.setAnimationBeginsFromCurrentState(true); UIView.setAnimationTransition(.flipFromLeft, for: v, cache: true); UIView.commitAnimations()
    let inner = UISegmentedControl(items: ["a", "b"]).subviews
#if _runtime(_ObjC)
    let lens = "_UILensHandle"  // Another view has Apple's name there, and two classes can't share one
#else
    let lens = "_UILiquidLensView"
#endif
    check(inner.filter { String(describing: type(of: $0)) == "UISegment" }.count == 2 && inner.contains { NSStringFromClass(type(of: $0)) == lens }, "names of inner views")
    check("\(type(of: v)) \(type(of: s)) \(type(of: 1))" == "UIView Swipe Int" && NSStringFromClass(type(of: UILabel())).hasSuffix("UILabel"), "names of other classes")
    check(UISegmentedControl.noSegment == -1 && UISegmentedControl().selectedSegmentIndex == UISegmentedControl.noSegment, "noSegment")
    if failed > 100 { _ = Bundle.main.loadNibNamed("Missing", owner: nil, options: nil)?.first as? UIView }  // stops the app, as Apple's does
    let a = UIView(); v.addSubview(a)
    let c = a.widthAnchor.constraint(lessThanOrEqualTo: v.widthAnchor, multiplier: 2, constant: 3); check(c.multiplier == 2 && c.constant == 3 && c.relation == .lessThanOrEqual, "constraints")
    check(a.widthAnchor.constraint(greaterThanOrEqualTo: v.widthAnchor, multiplier: 2, constant: 3).relation == .greaterThanOrEqual, "constraints")
    check(a.topAnchor.constraint(lessThanOrEqualToSystemSpacingBelow: v.topAnchor, multiplier: 2).constant == 16 && a.leadingAnchor.constraint(equalToSystemSpacingAfter: v.leadingAnchor, multiplier: 1).constant == 8, "spacing")
    let t = CATransition(); t.startProgress = 0.2; check(t.endProgress == 1, "progress")
    _ = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal, options: [.interPageSpacing: 10])
    check(UIColor.groupTableViewBackground == .systemGroupedBackground, "colors")
    check(UIColor.darkText == .black && UIColor.lightText != .white, "text colors")
    UIMenuController.shared.arrowDirection = .up; check(UIMenuController.shared.arrowDirection == .up, "arrows")
    var style = UIUserInterfaceStyle.unspecified; UITraitCollection(userInterfaceStyle: .dark).performAsCurrent { style = UITraitCollection.current.userInterfaceStyle }; check(style == .dark, "performAsCurrent")
    let item: any Labelled = UINavigationItem(title: "a"); check(item.accessibilityLabel == nil, "navigation items")
    UINavigationController(rootViewController: UIViewController()).toolbar?.isTranslucent = true
    let h: UITableViewHeaderFooterView? = UITableView().headerView(forSection: 0); check(h == nil, "headerView")
    let b = Batches(); var own = 0; b.now { own += 1 }; check(own == 1 && b.ran == 2 && b.asked == 4, "batches \(own) \(b.ran) \(b.asked)")
    let field: any UITextInput = UITextField(); check(field.textInputView?.isHidden != true, "a text input's view can be treated as optional")
    var source = "a b".mutableCopy() as AnyObject; check(source.range(of: " ").location == 1 && source.components(separatedBy: " ") == ["a", "b"], "text as any object"); source = NSMutableString(string: "c"); check(source as! String == "c", "text as any object")
    let turn = CAKeyframeAnimation(keyPath: "position"); turn.rotationMode = .rotateAuto; check(turn.rotationMode == .rotateAuto && Bubble().lineWidth == 3 && UIDatePicker().roundsToMinuteInterval, "layers with a coder, rotation")
    check(Plain.other(Swipe()) && Plain.double(1) == 2, "calls without labels stay as they are")
    let window = UIApplication.shared.delegate?.window; check(window??.isHidden != true, "a delegate's window in a constant")
    let session = UIApplication.shared.openSessions.first; session?.stateRestorationActivity = NSUserActivity(activityType: "a"); check(session == nil || session!.stateRestorationActivity?.activityType == "a", "a session's activity")
    check(List().index(ofAccessibilityElement: 1) == 5, "index")
    #if !_runtime(_ObjC) || REWRITTEN  // The rewriter turns these casts into calls, for the compiler for Objective-C too.
    let wide = UIFont.systemFont(ofSize: 17, weight: .bold) as CTFont, face = CTFontCreateCopyWithAttributes(wide, 20, nil, nil) as Face
    check(face.pointSize == 20 && face.fontDescriptor.symbolicTraits.contains(.traitBold) && [wide].map { $0 as UIFont }.first?.pointSize == 17, "fonts of both kinds")
    #endif
    check(UIKeyboardHIDUsage.keyboardLockingCapsLock.rawValue == 0x82 && UIKeyboardHIDUsage.keyboardLANG9.rawValue == 0x98 && UIButton(type: .roundedRect).buttonType == .system, "keys and buttons")
    var ours = UIButton.Configuration.plain(); ours.asOwn(); check(ours.title == "own" && ours.background.cornerRadius == 14, "a configuration's members without self")
    var tinted = UIButton.Configuration.plain(); tinted.activityIndicatorColorTransformer = .init { _ in .white }; tinted.indicatorColorTransformer = .init { _ in .red }
    check(tinted.activityIndicatorColorTransformer?.transform(.blue) == .white && tinted.indicatorColorTransformer?.transform(.blue) == .red && tinted.imageColorTransformer == nil, "colors of a button's parts")
    check(UITapGestureRecognizer().modifierFlags.isEmpty && UIPointerRegionRequest().modifiers.isEmpty, "modifiers"); _ = UIPointerStyle(shape: .verticalBeam(length: 10))
    #if !_runtime(_ObjC)
    check(width(UIFont.systemFont(ofSize: 9)) == 9 && width(wide) == 17, "either font as a CTFont")
    check(CTFontGetSize(Sized(font: UIFont.systemFont(ofSize: 9)).font) == 9 && Sized(font: wide, scale: 2).scale == 2, "either font for a struct's CTFont")
    check(UIView.Keep.small.countLimit == 3, "Self() of a cache")
    #endif
    #if !_runtime(_ObjC) || REWRITTEN
    let base = UIFont.monospacedSystemFont(ofSize: 12, weight: .regular), line = CTLineCreateWithAttributedString(NSAttributedString(string: "漢", attributes: [.font: base, .underlineStyle: 1]))
    for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
      let own = CTRunGetAttributes(run) as NSDictionary, all = CTRunGetAttributes(run) as? [NSAttributedString.Key: Any] ?? [:]
      let used = own.object(forKey: NSAttributedString.Key.font.rawValue as NSString) as? Face
      check(used != nil && used?.fontName != base.fontName && all[.underlineStyle] as? Int == 1 && all[.font] as? UIFont == used, "the font of a run")
    }
    #endif
    let seen = NSHashTable<any Watching>.weakObjects(), one = Watcher(); seen.add(one); check(seen.allObjects.count == 1, "tables of protocols")
    UIPasteboard.general.string = "a"; check(!UIPasteboard.general.types.isEmpty, "pasteboard types")
    v.accessibilityTextualContext = .console; check(v.accessibilityTextualContext == .console, "textual context")
    let spinner = Spinner(); spinner.setValue("dots", forKey: "kindName"); check(spinner.kind == "dots", "a property for Interface Builder")
    let parts: [UIView] = [UIView(), UILabel(), UIScrollView(), UITableView(), PartCard()]
    let partNames = parts.map { $0.partNames.joined(separator: "+") }.joined(separator: " ")
    check(partNames == "view view scroll table view+card", "a property of an extension that others override: \(partNames)")
    let inked = UILabel(); inked.setValue("blue", forKey: "inkName"); inked.setValue(2.5, forKey: "inkDepth"); check(inks == ["blue", "2.5"], "properties for Interface Builder in an extension")
    check(UIApplication.value(forKeyPath: #keyPath(UIApplication.shared)) != nil && UIImage.add.isSymbolImage && UIImage.checkmark.isSymbolImage && UIImage.actions.isSymbolImage, "shared application and icons")
    let still = UIScrollView(); still.bouncesVertically = false; still.stopScrollingAndZooming(); check(still.bouncesHorizontally && !still.isScrollAnimating && !still.isZoomAnimating, "scrolling")
    let log = Log(); log.contentOffset = CGPoint(x: 0, y: 5); check(log.moves == 1 && !v.hasAmbiguousLayout, "offset")
    let red = NSMutableAttributedString(string: "a", attributes: [.foregroundColor: UIColor.red]); red.append(NSAttributedString(string: "b", attributes: [.foregroundColor: UIColor.red]))
    check(Set([Line(text: red), Line(text: NSAttributedString(string: "ab", attributes: [.foregroundColor: UIColor.red]))]).count == 1, "equal texts")
    let writer = NSKeyedArchiver(requiringSecureCoding: false); Archived().encode(with: writer); writer.finishEncoding()
    check((try? NSKeyedUnarchiver(forReadingFrom: writer.encodedData))?.decodeObject(forKey: "kind") as? String == "tab", "a view that is written to an archive")
    print(failed == 0 ? "library names: passed" : "library names: \(failed) failed"); exit(failed == 0 ? 0 : 1)
  }
}

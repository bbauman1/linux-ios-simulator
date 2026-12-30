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
    print(failed == 0 ? "library names: passed" : "library names: \(failed) failed"); exit(failed == 0 ? 0 : 1)
  }
}

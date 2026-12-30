import UIKit
// Spellings that open source libraries use
final class Swipe: NSObject {}
final class Named: NSObject { var accessibilityLabel: String? = "own" }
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
final class Owner: NSObject { @objc func stopped() {} }
@main @MainActor struct Main {
  static var failed = 0
  static func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAILED: \(what)") } }
  static func main() {
    let s = Swipe(); s.accessibilityLabel = "Delete"; s.isAccessibilityElement = true; s.accessibilityTraits = .button
    check(s.accessibilityLabel == "Delete" && s.isAccessibilityElement && s.accessibilityTraits == .button, "accessibility of any object")
    check(Swipe().accessibilityLabel == nil && Named().accessibilityLabel == "own", "other objects")
    let v = UIView(); v.accessibilityLabel = "View"; check(v.accessibilityLabel == "View", "views")
    check(Stack(frame: .zero).mark == 1 && Notes(frame: .zero).text == "ready" && Notes().text == "ready", "initializers")
    let l = CALayer(); l.setValue(2, forKeyPath: "transform.scale"); check(l.transform.m11 == 2 && (l.value(forKeyPath: "transform.scale") as? NSNumber)?.doubleValue == 2, "key paths"); l.minificationFilterBias = 1
    UIView.beginAnimations("a", context: nil); UIView.setAnimationDuration(0.3); UIView.setAnimationCurve(.easeIn); UIView.setAnimationDelay(0); UIView.setAnimationRepeatCount(1)
    UIView.setAnimationDelegate(Owner()); UIView.setAnimationDidStop(#selector(Owner.stopped)); UIView.setAnimationBeginsFromCurrentState(true); UIView.setAnimationTransition(.flipFromLeft, for: v, cache: true); UIView.commitAnimations()
    check(UISegmentedControl.noSegment == -1 && UISegmentedControl().selectedSegmentIndex == UISegmentedControl.noSegment, "noSegment")
    check(Bundle.main.loadNibNamed("Missing", owner: nil, options: nil) == nil, "loadNibNamed")
    let a = UIView(); v.addSubview(a)
    let c = a.widthAnchor.constraint(lessThanOrEqualTo: v.widthAnchor, multiplier: 2, constant: 3); check(c.multiplier == 2 && c.constant == 3 && c.relation == .lessThanOrEqual, "constraints")
    check(a.widthAnchor.constraint(greaterThanOrEqualTo: v.widthAnchor, multiplier: 2, constant: 3).relation == .greaterThanOrEqual, "constraints")
    check(a.topAnchor.constraint(lessThanOrEqualToSystemSpacingBelow: v.topAnchor, multiplier: 2).constant == 16 && a.leadingAnchor.constraint(equalToSystemSpacingAfter: v.leadingAnchor, multiplier: 1).constant == 8, "spacing")
    let t = CATransition(); t.startProgress = 0.2; check(t.endProgress == 1, "progress")
    _ = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal, options: [.interPageSpacing: 10])
    check(UIColor.groupTableViewBackground == .systemGroupedBackground, "colors")
    let h: UITableViewHeaderFooterView? = UITableView().headerView(forSection: 0); check(h == nil, "headerView")
    check(List().index(ofAccessibilityElement: 1) == 5, "index")
    print(failed == 0 ? "library names: passed" : "library names: \(failed) failed"); exit(failed == 0 ? 0 : 1)
  }
}

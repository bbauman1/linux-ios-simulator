// Subclasses override a weak property of UIKit's with and without the word weak, as they can on iOS.
import UIKit

final class Guard: NSObject, UIGestureRecognizerDelegate, UITableViewDelegate {}
final class Pan: UIPanGestureRecognizer {
    var set = 0
    override weak var delegate: UIGestureRecognizerDelegate? {
        get { super.delegate }
        set { set += 1; super.delegate = newValue }
    }
}
final class Tap: UITapGestureRecognizer {
    var set = 0
    override var delegate: (any UIGestureRecognizerDelegate)? { didSet { set += 1 } }
}
final class Scroller: UITableView {
    var set = 0
    override weak var delegate: UITableViewDelegate? { didSet { set += 1 } }
}
@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAILED \(what)") } }
        let pan = Pan(), tap = Tap(), scroller = Scroller(), plain = UITapGestureRecognizer()
        autoreleasepool {
            let g = Guard()
            pan.delegate = g; tap.delegate = g; scroller.delegate = g; plain.delegate = g
            check(pan.set == 1 && tap.set == 1 && scroller.set == 1, "overrides hear of a new delegate")
            check(pan.delegate === g && tap.delegate === g && scroller.delegate === g && plain.delegate === g, "the delegate is kept while it lives")
            withExtendedLifetime(g) {}
        }
        check(pan.delegate == nil && tap.delegate == nil && scroller.delegate == nil && plain.delegate == nil, "nobody holds the delegate")
        let path: ReferenceWritableKeyPath<UIGestureRecognizer, (any UIGestureRecognizerDelegate)?> = \.delegate
        check(plain[keyPath: path] == nil, "key paths")
        print(failed == 0 ? "weak overrides: all passed" : "weak overrides: \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}

import SwiftUI
import UIKit

// What popular libraries do with UIKit: types known only when the app runs, layers with properties of their own, overrides of an
// app's own methods in extensions, labels on plain objects.
extension CALayer {
    @objc func kind() -> String { "layer" }
}
extension CAGradientLayer {
    override func kind() -> String { "gradient on " + super.kind() }
}
final class Counter: CALayer {
    static var drawn = 0
    @NSManaged var frameNumber: CGFloat
    @NSManaged var title: String?
    override class func needsDisplay(forKey key: String) -> Bool { key == "frameNumber" || super.needsDisplay(forKey: key) }
    override func display() { Counter.drawn += 1 }
}
// As Lottie draws on the main thread: a copy takes the value over, and an action starts at what shows.
final class Player: CALayer {
    static var asked = 0
    @NSManaged var currentFrame: CGFloat
    override init() { super.init() }
    override init(layer: Any) { super.init(layer: layer); currentFrame = (layer as! Player).currentFrame }
    required init?(coder: NSCoder) { nil }
    override func action(forKey event: String) -> CAAction? {
        guard event == "currentFrame" else { return super.action(forKey: event) }
        Player.asked += 1
        let move = CABasicAnimation(keyPath: event); move.fromValue = presentation()?.currentFrame; return move
    }
}
// As Lottie follows its animations.
final class Follower: CALayer {
    @objc private var animationProgress: CGFloat = 0
    override init() { super.init() }
    override init(layer: Any) { super.init(layer: layer) }
    required init?(coder: NSCoder) { nil }
    func start() {
        let run = CABasicAnimation(keyPath: #keyPath(animationProgress))
        run.fromValue = 0; run.toValue = 1; run.duration = 2; run.timeOffset = 0.5; run.speed = 0
        add(run, forKey: #keyPath(animationProgress))
    }
    var shown: CGFloat { (presentation() ?? self).animationProgress }
}
class Badge: UIView {
    let words: String
    override init(frame: CGRect) { words = "made by its type"; super.init(frame: frame) }
    required init?(coder: NSCoder) { nil }
}
// Swift 6.4 leaves the private variables that have a value out of the initializer.
struct Row { let title: String; private var width = 3; private var hidden = Hidden(); var both: String { "\(title) \(width)" } }
private struct Hidden {}
final class Chooser: UIViewController { override func validate(_ command: UICommand) { command.title = "checked"; super.validate(command) } }
final class Stack: UIStackView {
    override init(frame: CGRect) { super.init(frame: frame) }
    required init(coder: NSCoder) { super.init(coder: coder) }
}
@MainActor func make<V: UIView>(_ type: V.Type) -> V { V(frame: CGRect(x: 0, y: 0, width: 5, height: 5)) }
func name<T: UIView>(_: T.Type) -> String { T.description() }

@main struct Main {
    @MainActor static func main() {
        var failures = 0
        func check(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("FAILED: \(what)") } }
        check(CALayer().kind() == "layer" && CAGradientLayer().kind() == "gradient on layer", "an override in an extension of a UIKit class")
        let layer = Counter(); layer.bounds.size = CGSize(width: 9, height: 9)  // one without a size waits with drawing
        check(layer.frameNumber == 0 && layer.title == nil, "values that nobody set")
        layer.frameNumber = 2.5; layer.title = "a"
        check(layer.frameNumber == 2.5 && layer.title == "a", "values of a layer's own properties")
        layer.displayIfNeeded()
        check(Counter.drawn == 1, "a property that needs a redraw: \(Counter.drawn)")
        let follower = Follower()
        follower.start()
        check(abs(follower.shown - 0.25) < 0.001, "a layer's own property in its animation: \(follower.shown)")
        let player = Player(); player.currentFrame = 4
        check((player.presentation()?.currentFrame ?? 4) < 4 && player.currentFrame == 4 && Player.asked == 1, "a copy that sets a value asks for no action: \(Player.asked), \(player.presentation()?.currentFrame ?? -1)")  // the action is under way
        let move = CABasicAnimation(keyPath: "frameNumber")
        move.fromValue = 0; move.toValue = 10; move.duration = 1; move.timeOffset = 0.3; move.speed = 0
        layer.add(move, forKey: "move")
        check(abs((layer.presentation()?.frameNumber ?? 0) - 3) < 0.01 && layer.frameNumber == 2.5, "an animated property that Core Animation keeps: \(layer.presentation()?.frameNumber ?? -1)")
        check(make(Badge.self).words == "made by its type" && make(Badge.self).frame.width == 5, "a view made from its type")
        check(name(Badge.self).hasSuffix(".Badge"), name(Badge.self))
        check(Row(title: "a").both == "a 3", "a structure with private variables"); let command = UICommand(title: "plain", action: #selector(UIResponder.copy(_:))); Chooser().validate(command); check(command.title == "checked", "a command that a controller checks")
        let stack = Stack(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        stack.axis = .vertical
        check(stack.axis == .vertical && stack.frame.width == 10, "a stack view with both initializers")
        let plain = NSObject(), view = UIView(), known: NSObject = view
        plain.accessibilityLabel = "plain"; plain.isAccessibilityElement = true
        known.accessibilityLabel = "view"
        check(plain.accessibilityLabel == "plain" && plain.isAccessibilityElement && NSObject().accessibilityLabel == nil, "a label on a plain object")
        check(view.accessibilityLabel == "view", "a view's label by way of NSObject")
        check(Bundle.main.loadNibNamed("Nowhere", owner: nil) == nil, "a nib that isn't there")
        check(CGRectGetMaxX(CGRectMake(1, 2, 3, 4)) == 4 && CGPointMake(1, 2).y == 2, "geometry functions")
        view.maximumContentSizeCategory = .large
        check(view.appliedContentSizeCategoryLimitsDescription.contains("any to"), view.appliedContentSizeCategoryLimitsDescription)
        print(failures == 0 ? "libraries: all passed" : "libraries: \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
}

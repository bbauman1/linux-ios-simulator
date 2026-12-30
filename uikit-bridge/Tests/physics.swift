// Checks UIDynamicAnimator from Swift: falling, landing, delegate calls and a behavior of the app's own. Run with scripts/test.sh.
import UIKit

/// Moves the simulator's clock.
let advance = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Ball: UIView {
    override var collisionBoundsType: UIDynamicItemCollisionBoundsType { .ellipse }
}
final class Drop: UIDynamicBehavior {
    let gravity = UIGravityBehavior(), collision = UICollisionBehavior(), item = UIDynamicItemBehavior()
    override init() {
        super.init()
        collision.translatesReferenceBoundsIntoBoundary = true
        collision.collisionMode = [.boundaries]
        item.elasticity = 0.4; item.allowsRotation = false
        [gravity, collision, item].forEach(addChildBehavior)
    }
    func add(_ view: UIView) { gravity.addItem(view); collision.addItem(view); item.addItem(view) }
}
final class Listener: NSObject, UICollisionBehaviorDelegate, UIDynamicAnimatorDelegate {
    var hits = 0, paused = 0
    func collisionBehavior(_ behavior: UICollisionBehavior, beganContactFor item: any UIDynamicItem, withBoundaryIdentifier identifier: (any NSCopying)?, at p: CGPoint) {
        if identifier == nil, item is Ball { hits += 1 }
    }
    func dynamicAnimatorDidPause(_ animator: UIDynamicAnimator) { paused += 1 }
}
@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        let window = UIWindow(frame: UIScreen.main.bounds), page = UIViewController()
        window.rootViewController = page
        window.makeKeyAndVisible(); window.layoutIfNeeded()
        let ball = Ball(frame: CGRect(x: 100, y: 500, width: 60, height: 60))
        page.view.addSubview(ball)
        let animator = UIDynamicAnimator(referenceView: page.view), drop = Drop(), listener = Listener()
        animator.delegate = listener; drop.collision.collisionDelegate = listener
        drop.add(ball)
        animator.addBehavior(drop)
        check("running", animator.isRunning && drop.gravity.dynamicAnimator === animator && drop.childBehaviors.count == 3)
        advance(6)
        check("landed \(ball.center) \(listener.hits)", abs(ball.center.y - (page.view.bounds.height - 30)) < 1 && listener.hits > 1 && listener.paused == 1)
        animator.removeAllBehaviors()
        let field = UIFieldBehavior.radialGravityField(position: CGPoint(x: 300, y: 300))
        field.region = UIRegion(radius: 100).byUnion(with: UIRegion(size: CGSize(width: 10, height: 2000)))
        check("region", field.region.contains(CGPoint(x: 0, y: 900)) && !field.region.contains(CGPoint(x: 101, y: 0)) && UIRegion.infinite.contains(.zero))
        let push = UIPushBehavior(items: [ball], mode: .instantaneous)
        push.setAngle(-.pi / 2, magnitude: 1)
        let rope = UIAttachmentBehavior(item: ball, attachedToAnchor: ball.center)
        check("kinds", push.mode == .instantaneous && rope.attachedBehaviorType == .anchor && rope.length == 0)
        let before = ball.center.y
        animator.addBehavior(push)
        advance(0.3)
        check("pushed", ball.center.y < before - 20 && !push.active)
        print(failed == 0 ? "physics: all passed" : "\(failed) failed")
        if failed > 0 { exit(1) }
    }
}

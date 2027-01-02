import Foundation
@_spi(Host) import SwiftUI
import UIKit

extension UIView {
    /// Changes UIKit's views with one of SwiftUI's animations.
    public static func animate(_ animation: SwiftUI.Animation, changes: () -> Void, completion: (() -> Void)? = nil) {
        // UIKit runs the changes right away, but keeps its block for longer than they may be kept.
        final class Loan { var run: (() -> Void)? }
        let loan = Loan()
        func lend(_ start: () -> Void) { withoutActuallyEscaping(changes) { loan.run = $0; start(); loan.run = nil } }
        var curve = animation.curve, delay = 0.0, speed = 1.0, times: Int? = 1, reverses = false
        unwrap: while true {
            switch curve {
            case .delay(let d, let inner): delay += d / speed; curve = inner
            case .speed(let s, let inner): speed *= s; curve = inner
            case .repeating(let count, let back, let inner): (times, reverses, curve) = (count, back, inner)
            default: break unwrap
            }
        }
        if times != 1 {
            // Animators run once. UIView's own repeating takes the plain curves.
            var duration = 0.35, options: UIView.AnimationOptions = [.allowUserInteraction]
            if times == nil { options.insert(reverses ? [.repeat, .autoreverse] : .repeat) }
            switch curve {
            case .bezier(0, 0, 1, 1, let d): duration = d; options.insert(.curveLinear)
            case .bezier(_, _, _, _, let d): duration = d
            case .spring(let response, _), .thrown(let response, _, _): duration = response
            default: break
            }
            lend {
                UIView.animate(withDuration: duration / speed, delay: delay, options: options, animations: {
                    if let times { UIView.modifyAnimations(withRepeatCount: CGFloat(times), autoreverses: reverses) { loan.run?() } } else { loan.run?() }
                }, completion: { _ in completion?() })
            }
            return
        }
        let duration: TimeInterval, timing: any UITimingCurveProvider
        switch curve {
        case .bezier(let x1, let y1, let x2, let y2, let d):
            (duration, timing) = (d / speed, UICubicTimingParameters(controlPoint1: CGPoint(x: x1, y: y1), controlPoint2: CGPoint(x: x2, y: y2)))
        case .spring(let response, let fraction):
            let turns = 2 * Double.pi * speed / max(response, 0.001)
            // With a mass, stiffness and damping, the animator finds out itself how long the spring needs.
            (duration, timing) = (0, UISpringTimingParameters(mass: 1, stiffness: turns * turns, damping: 2 * fraction * turns, initialVelocity: .zero))
        case .thrown(let response, let fraction, let velocity):
            let turns = 2 * Double.pi * speed / max(response, 0.001)
            (duration, timing) = (0, UISpringTimingParameters(mass: 1, stiffness: turns * turns, damping: 2 * fraction * turns, initialVelocity: CGVector(dx: velocity * speed, dy: velocity * speed)))
        default:
            (duration, timing) = ((animation.duration.isFinite ? animation.duration : 0.35) / speed, UICubicTimingParameters(animationCurve: .easeInOut))
        }
        let animator = UIViewPropertyAnimator(duration: duration, timingParameters: timing)
        lend {
            animator.addAnimations { loan.run?() }
            if let completion { animator.addCompletion { _ in completion() } }
            if delay > 0 { animator.startAnimation(afterDelay: delay) } else { animator.startAnimation() }
        }
    }
}

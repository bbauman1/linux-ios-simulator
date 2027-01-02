import Foundation

/// The motion of a spring, as a function of time.
public struct Spring: Hashable, Sendable {
    /// Seconds of one swing without damping.
    public let response: Double
    public let dampingRatio: Double
    public init(response: Double, dampingRatio: Double) { (self.response, self.dampingRatio) = (response, dampingRatio) }
    public init(duration: TimeInterval = 0.5, bounce: Double = 0) { self.init(response: duration, dampingRatio: bounce >= 0 ? 1 - bounce : 1 / (1 + bounce)) }
    public init(mass: Double = 1, stiffness: Double, damping: Double, allowOverDamping: Bool = false) {
        let ratio = damping / (2 * (stiffness * mass).squareRoot())
        self.init(response: 2 * .pi * (mass / stiffness).squareRoot(), dampingRatio: allowOverDamping ? ratio : min(ratio, 1))
    }
    public static var smooth: Spring { smooth() }
    public static var snappy: Spring { snappy() }
    public static var bouncy: Spring { bouncy() }
    public static func smooth(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Spring { Spring(duration: duration, bounce: extraBounce) }
    public static func snappy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Spring { Spring(duration: duration, bounce: 0.15 + extraBounce) }
    public static func bouncy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Spring { Spring(duration: duration, bounce: 0.3 + extraBounce) }

    public var duration: TimeInterval { response }
    public var bounce: Double { dampingRatio <= 1 ? 1 - dampingRatio : 1 / dampingRatio - 1 }
    public var mass: Double { 1 }
    public var stiffness: Double { frequency * frequency }
    public var damping: Double { 2 * dampingRatio * frequency }
    public var settlingDuration: TimeInterval { Animation.Curve.spring(response: response, dampingFraction: dampingRatio).duration }
    private var frequency: Double { response > 0 ? 2 * .pi / response : .infinity }

    public func value<V: VectorArithmetic>(target: V, initialVelocity: V = .zero, time: TimeInterval) -> V {
        let (rest, speed) = parts(time)
        return target.scaled(1 - rest) + initialVelocity.scaled(speed)
    }
    public func velocity<V: VectorArithmetic>(target: V, initialVelocity: V = .zero, time: TimeInterval) -> V {
        let step = 1e-5, a = value(target: target, initialVelocity: initialVelocity, time: max(time - step, 0)), b = value(target: target, initialVelocity: initialVelocity, time: time + step)
        return (b - a).scaled(1 / (time + step - max(time - step, 0)))
    }
    /// What is left of a distance of 1, and how far a starting speed of 1 has carried.
    private func parts(_ t: Double) -> (rest: Double, speed: Double) {
        guard t > 0 else { return (1, 0) }
        guard response > 0 else { return (0, 0) }
        let w = frequency, z = dampingRatio
        if abs(z - 1) < 1e-6 { return (exp(-w * t) * (1 + w * t), t * exp(-w * t)) }
        if z < 1 {
            let d = w * (1 - z * z).squareRoot(), fall = exp(-z * w * t)
            return (fall * (cos(d * t) + z * w / d * sin(d * t)), fall * sin(d * t) / d)
        }
        let root = (z * z - 1).squareRoot(), a = -w * (z - root), b = -w * (z + root)
        return ((b * exp(a * t) - a * exp(b * t)) / (b - a), (exp(a * t) - exp(b * t)) / (a - b))
    }
}
extension VectorArithmetic { fileprivate func scaled(_ factor: Double) -> Self { scaled(by: factor) } }

/// Maps the part of the time that has passed to the part of the way that is done.
public struct UnitCurve: Hashable, Sendable {
    private enum Kind: Hashable { case bezier(Double, Double, Double, Double), circularIn, circularOut, circularInOut }
    private let kind: Kind
    public static let linear = bezier(0, 0, 1, 1), easeIn = bezier(0.42, 0, 1, 1), easeOut = bezier(0, 0, 0.58, 1), easeInOut = bezier(0.42, 0, 0.58, 1)
    /// The same curve under the name that Core Animation has for it.
    public static let easeInEaseOut = easeInOut
    public static let circularEaseIn = UnitCurve(kind: .circularIn), circularEaseOut = UnitCurve(kind: .circularOut), circularEaseInOut = UnitCurve(kind: .circularInOut)
    public static func bezier(startControlPoint a: UnitPoint, endControlPoint b: UnitPoint) -> UnitCurve { bezier(a.x, a.y, b.x, b.y) }
    private static func bezier(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> UnitCurve { UnitCurve(kind: .bezier(min(max(x1, 0), 1), y1, min(max(x2, 0), 1), y2)) }

    public func value(at progress: Double) -> Double {
        let t = min(max(progress, 0), 1)
        switch kind {
        case .bezier(let x1, let y1, let x2, let y2): return Animation.Curve.bezier(x1, y1, x2, y2, duration: 1).progress(t)
        case .circularIn: return 1 - (1 - t * t).squareRoot()
        case .circularOut: return (1 - (1 - t) * (1 - t)).squareRoot()
        case .circularInOut: return t < 0.5 ? (1 - (1 - 4 * t * t).squareRoot()) / 2 : (1 + (1 - 4 * (1 - t) * (1 - t)).squareRoot()) / 2
        }
    }
    public func velocity(at progress: Double) -> Double {
        let a = max(progress - 1e-5, 0), b = min(progress + 1e-5, 1)
        return b > a ? (value(at: b) - value(at: a)) / (b - a) : 0
    }
    public var inverse: UnitCurve {
        switch kind {
        case .bezier(let x1, let y1, let x2, let y2): UnitCurve(kind: .bezier(y1, x1, y2, x2))
        case .circularIn: .circularEaseOut
        case .circularOut: .circularEaseIn
        case .circularInOut: self
        }
    }
    fileprivate var curve: (Double, Double, Double, Double) {
        switch kind {
        case .bezier(let a, let b, let c, let d): (a, b, c, d)
        // Close cubic fits: the drawing side plays Beziers.
        case .circularIn: (0.55, 0, 1, 0.45)
        case .circularOut: (0, 0.55, 0.45, 1)
        case .circularInOut: (0.85, 0, 0.15, 1)
        }
    }
}
extension Animation {
    public static func timingCurve(_ curve: UnitCurve, duration: TimeInterval) -> Animation { let c = curve.curve; return timingCurve(c.0, c.1, c.2, c.3, duration: duration) }
    public static func spring(_ spring: Spring, blendDuration: TimeInterval = 0) -> Animation { Animation(curve: .spring(response: spring.response, dampingFraction: spring.dampingRatio)) }
    public static func interpolatingSpring(duration: TimeInterval = 0.5, bounce: Double = 0, initialVelocity: Double = 0) -> Animation { interpolatingSpring(Spring(duration: duration, bounce: bounce), initialVelocity: initialVelocity) }
    public static func interpolatingSpring(_ spring: Spring, initialVelocity: Double = 0) -> Animation {
        initialVelocity == 0 ? .spring(spring) : Animation(curve: .thrown(response: spring.response, dampingFraction: spring.dampingRatio, velocity: initialVelocity))
    }
    public static func interpolatingSpring(mass: Double = 1, stiffness: Double, damping: Double, initialVelocity: Double = 0) -> Animation { interpolatingSpring(Spring(mass: mass, stiffness: stiffness, damping: damping, allowOverDamping: true), initialVelocity: initialVelocity) }
    public static func interactiveSpring(response: Double = 0.15, dampingFraction: Double = 0.86, blendDuration: TimeInterval = 0.25) -> Animation { spring(response: response, dampingFraction: dampingFraction) }
    public static func smooth(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { spring(.smooth(duration: duration, extraBounce: extraBounce)) }
    public static func snappy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { spring(.snappy(duration: duration, extraBounce: extraBounce)) }
    public static func bouncy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { spring(.bouncy(duration: duration, extraBounce: extraBounce)) }
}

/// Seconds on a clock that never jumps. Hosts that play animations on a clock of their own replace it.
@_disfavoredOverload public func CACurrentMediaTime() -> CFTimeInterval { MediaClock.now() }
@_spi(Host) public enum MediaClock { nonisolated(unsafe) public static var now: @Sendable () -> Double = { ProcessInfo.processInfo.systemUptime } }

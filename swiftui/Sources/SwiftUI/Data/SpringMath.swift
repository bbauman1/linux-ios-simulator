import Foundation

// The parts of springs and animations that apps call to work out motion themselves.

extension VectorArithmetic {
    public func scaled(by rhs: Double) -> Self { var copy = self; copy.scale(by: rhs); return copy }
    public mutating func interpolate(towards other: Self, amount: Double) { self += (other - self).scaled(by: amount) }
    public func interpolated(towards other: Self, amount: Double) -> Self { var copy = self; copy.interpolate(towards: other, amount: amount); return copy }
}
extension Spring {
    /// The spring with this damping that has come within `epsilon` of its target after this time.
    public init(settlingDuration: TimeInterval, dampingRatio: Double, epsilon: Double = 0.001) {
        // The time grows in proportion to the response, so one try tells the rest.
        let time = Spring(response: 1, dampingRatio: dampingRatio).settlingDuration(target: 1, epsilon: epsilon)
        self.init(response: time > 0 ? settlingDuration / time : settlingDuration, dampingRatio: dampingRatio)
    }
    /// From when on the value stays within `epsilon` of the target.
    public func settlingDuration<V: VectorArithmetic>(target: V, initialVelocity: V = .zero, epsilon: Double) -> TimeInterval {
        guard response > 0, dampingRatio > 0, epsilon > 0 else { return dampingRatio > 0 ? 0 : .infinity }
        func isFar(_ time: Double) -> Bool { (value(target: target, initialVelocity: initialVelocity, time: time) - target).magnitudeSquared > epsilon * epsilon }
        /// Everything that still moves lies below a falling exponential. Its slowest part decides.
        let w = 2 * .pi / response, slowest = dampingRatio > 1 ? w * (dampingRatio - (dampingRatio * dampingRatio - 1).squareRoot()) : w * dampingRatio
        let size = target.magnitudeSquared.squareRoot() + initialVelocity.magnitudeSquared.squareRoot() / w
        guard size > 0 else { return 0 }
        let limit = max(log(size / epsilon) + 12, 0) / slowest, step = min(response / 200, limit / 50)
        guard step > 0 else { return 0 }
        var last = limit
        while last > 0, !isFar(last) { last -= step }
        guard last > 0 else { return 0 }
        var near = last + step
        for _ in 0..<30 { let middle = (last + near) / 2; if isFar(middle) { last = middle } else { near = middle } }
        return near
    }
    public func settlingDuration<V: Animatable>(fromValue: V, toValue: V, initialVelocity: V, epsilon: Double) -> TimeInterval {
        settlingDuration(target: toValue.animatableData - fromValue.animatableData, initialVelocity: initialVelocity.animatableData, epsilon: epsilon)
    }
    /// The push towards the target, less the damping.
    public func force<V: VectorArithmetic>(target: V, position: V, velocity: V) -> V { (target - position).scaled(by: stiffness) - velocity.scaled(by: damping) }
    public func force<V: Animatable>(fromValue: V, toValue: V, position: V, velocity: V) -> V {
        var result = fromValue
        result.animatableData = force(target: toValue.animatableData - fromValue.animatableData, position: position.animatableData, velocity: velocity.animatableData)
        return result
    }
    /// Moves on by a step of time.
    public func update<V: VectorArithmetic>(value: inout V, velocity: inout V, target: V, deltaTime: TimeInterval) {
        let way = target - value, start = velocity
        velocity = self.velocity(target: way, initialVelocity: start, time: deltaTime)
        value += self.value(target: way, initialVelocity: start, time: deltaTime)
    }
    public func value<V: Animatable>(fromValue: V, toValue: V, initialVelocity: V, time: TimeInterval) -> V {
        var result = fromValue
        result.animatableData += value(target: toValue.animatableData - fromValue.animatableData, initialVelocity: initialVelocity.animatableData, time: time)
        return result
    }
    public func velocity<V: Animatable>(fromValue: V, toValue: V, initialVelocity: V, time: TimeInterval) -> V {
        var result = fromValue
        result.animatableData = velocity(target: toValue.animatableData - fromValue.animatableData, initialVelocity: initialVelocity.animatableData, time: time)
        return result
    }
}

/// One of the system's own animations, for an app's animation that builds on it.
private struct CurveAnimation: CustomAnimation {
    let curve: Animation.Curve
    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? { time >= curve.duration ? nil : value.scaled(by: curve.progress(max(time, 0))) }
    func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V? {
        guard time < curve.duration else { return nil }
        let a = max(time - 1e-4, 0), b = time + 1e-4
        return value.scaled(by: (curve.progress(b) - curve.progress(a)) / (b - a))
    }
}
extension Animation {
    public var base: any CustomAnimation {
        if case .custom(let sampled) = curve, let own = sampled.original { return own }
        return CurveAnimation(curve: curve)
    }
    /// The part of `value` that is reached after this time, or nil when the animation is over.
    public func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? { base.animate(value: value, time: time, context: &context) }
    public func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V? { base.velocity(value: value, time: time, context: context) }
    public func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: TimeInterval, context: inout AnimationContext<V>) -> Bool { base.shouldMerge(previous: previous, value: value, time: time, context: &context) }
    /// Blending isn't followed: a new animation starts from where the last one was.
    public static func spring(duration: TimeInterval = 0.5, bounce: Double = 0, blendDuration: Double) -> Animation { spring(duration: duration, bounce: bounce) }
    @_disfavoredOverload public static func interactiveSpring(duration: TimeInterval = 0.15, extraBounce: Double = 0, blendDuration: TimeInterval = 0.25) -> Animation { spring(duration: duration, bounce: 0.14 + extraBounce) }
}
extension AnimationContext {
    /// The same moment for another part of the value.
    public func withState<T: VectorArithmetic>(_ state: AnimationState<T>) -> AnimationContext<T> {
        var other = AnimationContext<T>()
        (other.state, other.isLogicallyComplete, other.environment) = (state, isLogicallyComplete, environment)
        return other
    }
}

extension Animation {
    /// When code that waits for the animation goes on, while its last small moves may still run.
    public func logicallyComplete(after duration: TimeInterval) -> Animation { var copy = self; copy.logicalEnd = min(logicalEnd ?? .infinity, duration); return copy }
    func end(_ criteria: AnimationCompletionCriteria) -> TimeInterval { criteria == .logicallyComplete ? min(logicalEnd ?? .infinity, duration) : duration }
}

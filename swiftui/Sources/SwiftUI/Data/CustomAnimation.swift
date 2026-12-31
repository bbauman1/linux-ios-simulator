import Foundation

/// An animation that an app works out itself.
public protocol CustomAnimation: Hashable, Sendable {
    /// The part of `value` that is reached after some time, or nil once the animation is over.
    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V?
    func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V?
    func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: TimeInterval, context: inout AnimationContext<V>) -> Bool
}
extension CustomAnimation {
    public func velocity<V: VectorArithmetic>(value: V, time: TimeInterval, context: AnimationContext<V>) -> V? { nil }
    public func shouldMerge<V: VectorArithmetic>(previous: Animation, value: V, time: TimeInterval, context: inout AnimationContext<V>) -> Bool { false }
}
public protocol AnimationStateKey { associatedtype Value; static var defaultValue: Value { get } }
public struct AnimationState<Value: VectorArithmetic> {
    private var values: [ObjectIdentifier: Any] = [:]
    public init() {}
    public subscript<K: AnimationStateKey>(key: K.Type) -> K.Value { get { values[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue } set { values[ObjectIdentifier(key)] = newValue } }
}
public struct AnimationContext<Value: VectorArithmetic> {
    public var state = AnimationState<Value>()
    public internal(set) var isLogicallyComplete = false
    public internal(set) var environment = EnvironmentValues()
}
/// Runs an app's animation once over the way from 0 to 1, a step for every 120th of a second, since the animator can look at any time in any order.
@_spi(Host) public struct SampledAnimation: Hashable, Sendable {
    private let animation: AnyHashableSendable, steps: [Double]
    private static let rate = 120.0
    /// Longer animations are cut off, since nothing says how long they are.
    private static let limit = 20.0
    init(_ animation: some CustomAnimation) {
        var context = AnimationContext<Double>(), steps: [Double] = []
        while Double(steps.count) / Self.rate < Self.limit, let value = animation.animate(value: 1, time: Double(steps.count) / Self.rate, context: &context) { steps.append(value) }
        (self.animation, self.steps) = (AnyHashableSendable(animation), steps)
    }
    var duration: Double { Double(steps.count) / Self.rate }
    /// The animation as the app made it.
    var original: (any CustomAnimation)? { animation.base.base as? any CustomAnimation }
    func progress(_ time: Double) -> Double {
        let place = time * Self.rate, index = Int(place)
        guard index + 1 < steps.count else { return steps.last.map { index < steps.count ? $0 : 1 } ?? 1 }
        return steps[index] + (steps[index + 1] - steps[index]) * (place - Double(index))
    }
    public static func == (a: Self, b: Self) -> Bool { a.animation == b.animation }
    public func hash(into hasher: inout Hasher) { hasher.combine(animation) }
}
struct AnyHashableSendable: Hashable, @unchecked Sendable { let base: AnyHashable; init(_ base: some Hashable & Sendable) { self.base = AnyHashable(base) } }
extension Animation { public init<A: CustomAnimation>(_ base: A) { self.init(curve: .custom(SampledAnimation(base))) } }

import Foundation

/// Describes an animation. `Animator` plays it.
public struct Animation: Hashable, Sendable {
    @_spi(Host) public indirect enum Curve: Hashable, Sendable {
        case bezier(Double, Double, Double, Double, duration: Double)
        case spring(response: Double, dampingFraction: Double)
        /// A spring that begins with a speed, in whole ways per second.
        case thrown(response: Double, dampingFraction: Double, velocity: Double)
        case delay(Double, Curve)
        case speed(Double, Curve)
        case repeating(count: Int?, autoreverses: Bool, Curve)
        case custom(SampledAnimation)
    }
    @_spi(Host) public var curve: Curve
    /// When the app says it counts as over, though it still moves.
    var logicalEnd: Double?
    init(curve: Curve) { self.curve = curve }

    public static let `default` = Animation(curve: .spring(response: 0.55, dampingFraction: 1))
    /// What glass in a container uses in place of the default. It overshoots a little.
    static let glass = Animation(curve: .spring(response: 0.45, dampingFraction: 0.7))
    public static func timingCurve(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, duration: TimeInterval = 0.35) -> Animation {
        Animation(curve: .bezier(x1, y1, x2, y2, duration: duration))
    }
    public static func linear(duration: TimeInterval) -> Animation { timingCurve(0, 0, 1, 1, duration: duration) }
    public static func easeIn(duration: TimeInterval) -> Animation { timingCurve(0.42, 0, 1, 1, duration: duration) }
    public static func easeOut(duration: TimeInterval) -> Animation { timingCurve(0, 0, 0.58, 1, duration: duration) }
    public static func easeInOut(duration: TimeInterval) -> Animation { timingCurve(0.42, 0, 0.58, 1, duration: duration) }
    public static var linear: Animation { linear(duration: 0.35) }
    public static var easeIn: Animation { easeIn(duration: 0.35) }
    public static var easeOut: Animation { easeOut(duration: 0.35) }
    public static var easeInOut: Animation { easeInOut(duration: 0.35) }
    public static func spring(response: Double = 0.5, dampingFraction: Double = 0.825, blendDuration: TimeInterval = 0) -> Animation {
        Animation(curve: .spring(response: response, dampingFraction: dampingFraction))
    }
    public static func spring(duration: TimeInterval = 0.5, bounce: Double = 0) -> Animation {
        Animation(curve: .spring(response: duration, dampingFraction: bounce >= 0 ? 1 - bounce : 1 / (1 + bounce)))
    }
    public static var spring: Animation { spring(duration: 0.5, bounce: 0) }
    public static var smooth: Animation { spring(duration: 0.5, bounce: 0) }
    public static var interactiveSpring: Animation { .interactiveSpring() }
    public static var interpolatingSpring: Animation { .spring(Spring()) }
    public static var snappy: Animation { spring(duration: 0.5, bounce: 0.15) }
    public static var bouncy: Animation { spring(duration: 0.5, bounce: 0.3) }
    public func delay(_ delay: TimeInterval) -> Animation { Animation(curve: .delay(delay, curve)) }
    public func speed(_ speed: Double) -> Animation { Animation(curve: .speed(speed, curve)) }
    public func repeatCount(_ count: Int, autoreverses: Bool = true) -> Animation { Animation(curve: .repeating(count: count, autoreverses: autoreverses, curve)) }
    public func repeatForever(autoreverses: Bool = true) -> Animation { Animation(curve: .repeating(count: nil, autoreverses: autoreverses, curve)) }
}

public struct ScrollContentOffsetAdjustmentBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), disabled = Self(name: "disabled") }
public struct Transaction: Sendable {
    public var animation: Animation?
    public var disablesAnimations = false
    /// Whether a scroll view keeps its place when the content above changes size. Ours never moves by itself.
    public var scrollContentOffsetAdjustmentBehavior = ScrollContentOffsetAdjustmentBehavior.automatic
    /// Whether the change follows a finger. Ours take their speed from the gesture itself.
    public var tracksVelocity = false
    /// Whether one of many changes in a row made it, as when a slider is dragged.
    public var isContinuous = false
    public var scrollPositionUpdatePreservesVelocity = false
    /// Where a `ScrollPosition` that changes in this transaction puts its view.
    public var scrollTargetAnchor: UnitPoint?
    public var dismissBehavior = DismissBehavior.interactive
    /// For changes that go on by themselves for good, such as those of a `TimelineView`. Nobody has to wait for their end.
    var isEndless = false
    var completions: [(criteria: AnimationCompletionCriteria, run: @MainActor @Sendable () -> Void)] = []
    var values = Values()
    public init() {}
    /// Runs `completion` when the animation of this transaction is over, or at once without one.
    public mutating func addAnimationCompletion(criteria: AnimationCompletionCriteria = .logicallyComplete, _ completion: @escaping () -> Void) {
        nonisolated(unsafe) let completion = completion
        completions.append((criteria, { completion() }))
    }
    public init(animation: Animation?) { self.animation = animation }

    @TaskLocal private static var active = Transaction()
    static var current: Transaction { active }
    static func applying<R>(_ transaction: Transaction, _ body: () throws -> R) rethrows -> R {
        try $active.withValue(transaction, operation: body)
    }
}

public func withTransaction<Result>(_ transaction: Transaction, _ body: () throws -> Result) rethrows -> Result {
    guard !transaction.completions.isEmpty else { return try Transaction.applying(transaction, body) }
    var inner = transaction
    inner.completions = []
    let result = try Transaction.applying(inner, body)
    for (criteria, run) in transaction.completions {
        let duration = transaction.disablesAnimations ? 0 : transaction.animation?.end(criteria) ?? 0
        if duration < .infinity { DispatchQueue.main.asyncAfter(deadline: .now() + duration) { MainActor.assumeIsolated { run() } } }
    }
    return result
}
public struct DismissBehavior: Hashable, Sendable { let name: String; public static let interactive = Self(name: "interactive"), destructive = Self(name: "destructive") }
public func withAnimation<Result>(_ animation: Animation? = .default, _ body: () throws -> Result) rethrows -> Result {
    try Transaction.applying(Transaction(animation: animation), body)
}
/// Runs `completion` when the animation is over, or at once without one.
@MainActor public func withAnimation<Result>(_ animation: Animation? = .default, completionCriteria: AnimationCompletionCriteria = .logicallyComplete, _ body: () throws -> Result, completion: @escaping () -> Void) rethrows -> Result {
    let result = try withAnimation(animation, body)
    let duration = animation?.end(completionCriteria) ?? 0
    if duration < .infinity {
        nonisolated(unsafe) let completion = completion
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { completion() }
    }
    return result
}
public struct AnimationCompletionCriteria: Hashable, Sendable { let name: String; public static let logicallyComplete = Self(name: "logicallyComplete"), removed = Self(name: "removed") }

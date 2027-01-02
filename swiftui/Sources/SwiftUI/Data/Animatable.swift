import Foundation

public protocol VectorArithmetic: AdditiveArithmetic {
    mutating func scale(by rhs: Double)
    var magnitudeSquared: Double { get }
}
extension Double: VectorArithmetic {
    public mutating func scale(by rhs: Double) { self *= rhs }
    public var magnitudeSquared: Double { self * self }
}
extension Float: VectorArithmetic {
    public mutating func scale(by rhs: Double) { self *= Float(rhs) }
    public var magnitudeSquared: Double { Double(self * self) }
}
extension CGFloat: VectorArithmetic {
    public mutating func scale(by rhs: Double) { self *= CGFloat(rhs) }
    public var magnitudeSquared: Double { Double(self * self) }
}
public struct EmptyAnimatableData: VectorArithmetic, Sendable {
    public init() {}
    public static var zero: Self { .init() }
    public static func + (a: Self, b: Self) -> Self { a }
    public static func - (a: Self, b: Self) -> Self { a }
    public mutating func scale(by rhs: Double) {}
    public var magnitudeSquared: Double { 0 }
}
public struct AnimatablePair<First: VectorArithmetic, Second: VectorArithmetic>: VectorArithmetic {
    public var first: First, second: Second
    public init(_ first: First, _ second: Second) { (self.first, self.second) = (first, second) }
    public static var zero: Self { .init(.zero, .zero) }
    public static func + (a: Self, b: Self) -> Self { .init(a.first + b.first, a.second + b.second) }
    public static func - (a: Self, b: Self) -> Self { .init(a.first - b.first, a.second - b.second) }
    public mutating func scale(by rhs: Double) { first.scale(by: rhs); second.scale(by: rhs) }
    public var magnitudeSquared: Double { first.magnitudeSquared + second.magnitudeSquared }
}
extension AnimatablePair: Sendable where First: Sendable, Second: Sendable {}

public protocol Animatable {
    associatedtype AnimatableData: VectorArithmetic = EmptyAnimatableData
    nonisolated var animatableData: AnimatableData { get set }
}
extension Animatable where AnimatableData == EmptyAnimatableData {
    nonisolated public var animatableData: EmptyAnimatableData { get { .init() } set {} }
}

/// Animatable data as a flat list, so that the animator can treat everything as numbers. Data of
/// other types changes without animation.
private protocol NumberList {
    var numbers: [Double]? { get }
    init?(numbers: inout ArraySlice<Double>)
}
extension Double: NumberList {
    var numbers: [Double]? { [self] }
    init?(numbers: inout ArraySlice<Double>) { guard let n = numbers.popFirst() else { return nil }; self = n }
}
extension Float: NumberList {
    var numbers: [Double]? { [Double(self)] }
    init?(numbers: inout ArraySlice<Double>) { guard let n = numbers.popFirst() else { return nil }; self = Float(n) }
}
extension CGFloat: NumberList {
    var numbers: [Double]? { [Double(self)] }
    init?(numbers: inout ArraySlice<Double>) { guard let n = numbers.popFirst() else { return nil }; self = CGFloat(n) }
}
extension EmptyAnimatableData: NumberList {
    var numbers: [Double]? { [] }
    init?(numbers: inout ArraySlice<Double>) {}
}
extension AnimatablePair: NumberList {
    var numbers: [Double]? { AnimatableNumbers.list(first).flatMap { a in AnimatableNumbers.list(second).map { a + $0 } } }
    init?(numbers: inout ArraySlice<Double>) {
        guard let a = AnimatableNumbers.make(First.self, &numbers), let b = AnimatableNumbers.make(Second.self, &numbers) else { return nil }
        self.init(a, b)
    }
}
/// Any count of numbers that animate together, such as the points of a line in a chart. Lists of different lengths don't blend.
@_spi(Builders) public struct _AnimatableList: VectorArithmetic, Sendable {
    public var values: [Double]
    public init(_ values: [Double]) { self.values = values }
    public static var zero: Self { .init([]) }
    private static func join(_ a: Self, _ b: Self, _ sign: Double) -> Self {
        if a.values.isEmpty { return .init(b.values.map { $0 * sign }) }
        return b.values.count == a.values.count ? .init(zip(a.values, b.values).map { $0 + $1 * sign }) : a
    }
    public static func + (a: Self, b: Self) -> Self { join(a, b, 1) }
    public static func - (a: Self, b: Self) -> Self { join(a, b, -1) }
    public mutating func scale(by rhs: Double) { for i in values.indices { values[i] *= rhs } }
    public var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }
}
extension _AnimatableList: NumberList {
    var numbers: [Double]? { [Double(values.count)] + values }
    init?(numbers: inout ArraySlice<Double>) {
        guard let count = numbers.popFirst().map({ Int($0.rounded()) }), count >= 0, numbers.count >= count else { return nil }
        self.init(Array(numbers.prefix(count)))
        numbers = numbers.dropFirst(count)
    }
}
enum AnimatableNumbers {
    static func list<V: VectorArithmetic>(_ value: V) -> [Double]? { (value as? any NumberList)?.numbers }
    static func make<V: VectorArithmetic>(_ type: V.Type, _ numbers: inout ArraySlice<Double>) -> V? {
        guard let type = type as? any NumberList.Type else { return nil }
        return type.init(numbers: &numbers) as? V
    }
}

// MARK: - Curves

extension Animation {
    /// How far a change has come `time` seconds after it began: 0 at the start, 1 at the end.
    @_spi(Host) public func progress(at time: Double) -> Double { curve.progress(time) }
    /// Seconds until the change is done. Infinite for `repeatForever`.
    @_spi(Host) public var duration: Double { curve.duration }
}
extension Animation.Curve {
    /// A spring counts as settled once it stays within this part of the distance.
    private static let rest = 0.001
    var duration: Double {
        switch self {
        case .bezier(_, _, _, _, let duration): return max(duration, 0)
        case .spring(let response, let damping):
            guard response > 0 else { return 0 }
            let w = 2 * Double.pi / response, z = max(damping, 0.01)
            if z < 1 { return -log(Self.rest * (1 - z * z).squareRoot()) / (z * w) }
            // Critical damping needs a little longer than its slowest exponential.
            if z < 1.05 { return 9.24 / w }
            let slow = w * (z - (z * z - 1).squareRoot())
            return -log(Self.rest) / slow
        case .thrown(let response, let damping, let velocity):
            guard response > 0 else { return 0 }
            // The speed's part fades as fast as the rest, but starts out larger.
            let w = 2 * Double.pi / response, z = max(damping, 0.01), slow = z > 1 ? w * (z - (z * z - 1).squareRoot()) : w * z
            return Self.spring(response: response, dampingFraction: damping).duration + log(1 + abs(velocity) / w) / slow
        case .custom(let steps): return steps.duration
        case .delay(let delay, let base): return delay + base.duration
        case .speed(let speed, let base): return speed > 0 ? base.duration / speed : .infinity
        case .repeating(let count, _, let base): return count.map { Double(max($0, 1)) * base.duration } ?? (base.duration > 0 ? .infinity : 0)
        }
    }
    func progress(_ t: Double) -> Double {
        if t >= duration { return 1 }
        if t <= 0 { return 0 }
        switch self {
        case .bezier(let x1, let y1, let x2, let y2, let duration) where x1 == y1 && x2 == y2: return t / duration
        case .bezier(let x1, let y1, let x2, let y2, let duration):
            func at(_ a: Double, _ b: Double, _ s: Double) -> Double { 3 * (1 - s) * (1 - s) * s * a + 3 * (1 - s) * s * s * b + s * s * s }
            var low = 0.0, high = 1.0
            for _ in 0..<30 { let s = (low + high) / 2; if at(x1, x2, s) < t / duration { low = s } else { high = s } }
            return at(y1, y2, (low + high) / 2)
        case .spring(let response, let damping):
            let w = 2 * Double.pi / response, z = max(damping, 0.01)
            if z < 1 - 1e-6 {
                let d = w * (1 - z * z).squareRoot()
                return 1 - exp(-z * w * t) * (cos(d * t) + z * w / d * sin(d * t))
            }
            if z < 1 + 1e-6 { return 1 - exp(-w * t) * (1 + w * t) }
            let root = (z * z - 1).squareRoot(), a = -w * (z - root), b = -w * (z + root)
            return 1 - (b * exp(a * t) - a * exp(b * t)) / (b - a)
        case .thrown(let response, let damping, let velocity):
            let w = 2 * Double.pi / response, z = max(damping, 0.01), way = Self.spring(response: response, dampingFraction: damping).progress(t)
            if z < 1 - 1e-6 {
                let d = w * (1 - z * z).squareRoot()
                return way + velocity * exp(-z * w * t) * sin(d * t) / d
            }
            if z < 1 + 1e-6 { return way + velocity * t * exp(-w * t) }
            let root = (z * z - 1).squareRoot(), a = -w * (z - root), b = -w * (z + root)
            return way + velocity * (exp(a * t) - exp(b * t)) / (a - b)
        case .custom(let steps): return steps.progress(t)
        case .delay(let delay, let base): return base.progress(t - delay)
        case .speed(let speed, let base): return base.progress(t * speed)
        case .repeating(_, let autoreverses, let base):
            let length = base.duration, turn = (t / length).rounded(.down), value = base.progress(t - turn * length)
            return autoreverses && turn.truncatingRemainder(dividingBy: 2) == 1 ? 1 - value : value
        }
    }
}

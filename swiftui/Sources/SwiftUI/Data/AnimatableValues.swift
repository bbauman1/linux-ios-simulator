import Foundation

/// Any number of values that animate together.
public struct AnimatableValues<each Value: VectorArithmetic>: VectorArithmetic {
    public var value: (repeat each Value)
    public init(_ value: repeat each Value) { self.value = (repeat each value) }
    public static var zero: Self { Self(repeat (each Value).zero) }
    public static func + (a: Self, b: Self) -> Self { Self(repeat (each a.value) + (each b.value)) }
    public static func - (a: Self, b: Self) -> Self { Self(repeat (each a.value) - (each b.value)) }
    public static func == (a: Self, b: Self) -> Bool {
        for (x, y) in repeat (each a.value, each b.value) { guard x == y else { return false } }
        return true
    }
    public mutating func scale(by rhs: Double) {
        func scaled<V: VectorArithmetic>(_ v: V) -> V { var v = v; v.scale(by: rhs); return v }
        value = (repeat scaled(each value))
    }
    public var magnitudeSquared: Double {
        var sum = 0.0
        for v in repeat each value { sum += v.magnitudeSquared }
        return sum
    }
}
extension AnimatableValues: Sendable where repeat each Value: Sendable {}

/// Makes `animatableData` from the variables that a type stores.
@attached(member, names: named(animatableData)) @attached(extension, conformances: Animatable)
public macro Animatable() = #externalMacro(module: "SwiftUIMacros", type: "AnimatableMacro")
/// Leaves a variable out of `animatableData`.
@attached(peer) public macro AnimatableIgnored() = #externalMacro(module: "SwiftUIMacros", type: "PreviewableMacro")

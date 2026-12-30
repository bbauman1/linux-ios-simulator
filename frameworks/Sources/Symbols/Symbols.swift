// The effects for SF Symbols, as values. SwiftUI and UIKit animate them: `configuration` says what was chosen.

public struct SymbolEffectConfiguration: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case appear, disappear, bounce, breathe, pulse, rotate, scale, wiggle, variableColor, replace, automatic, drawOn, drawOff }
    public enum Layers: Hashable, Sendable { case byLayer, wholeSymbol, individually }
    public enum Direction: Hashable, Sendable { case up, down, left, right, forward, backward, clockwise, counterClockwise, angle(Double) }
    public enum Style: Hashable, Sendable { case plain, pulse, iterative, cumulative, downUp, upUp, offUp }
    public var kind: Kind
    public var layers: Layers?
    public var direction: Direction?
    public var style: Style?
    public var reverses: Bool?
    public var hidesInactive: Bool?
    public var isMagic: Bool?
    init(_ kind: Kind) { self.kind = kind }
    func with<Value>(_ path: WritableKeyPath<Self, Value?>, _ value: Value) -> Self { var copy = self; copy[keyPath: path] = value; return copy }
}

public protocol SymbolEffect: Sendable { var configuration: SymbolEffectConfiguration { get } }
/// Plays when one symbol replaces another.
public protocol ContentTransitionSymbolEffect {}
/// Plays when a view comes or goes.
public protocol TransitionSymbolEffect {}
/// Plays once for each change of a value.
public protocol DiscreteSymbolEffect {}
/// Lasts as long as it is active.
public protocol IndefiniteSymbolEffect {}

public struct AppearSymbolEffect: SymbolEffect, TransitionSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.appear)
    public var up: Self { Self(configuration: configuration.with(\.direction, .up)) }
    public var down: Self { Self(configuration: configuration.with(\.direction, .down)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
}
extension SymbolEffect where Self == AppearSymbolEffect { public static var appear: AppearSymbolEffect { AppearSymbolEffect() } }

public struct DisappearSymbolEffect: SymbolEffect, TransitionSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.disappear)
    public var up: Self { Self(configuration: configuration.with(\.direction, .up)) }
    public var down: Self { Self(configuration: configuration.with(\.direction, .down)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
}
extension SymbolEffect where Self == DisappearSymbolEffect { public static var disappear: DisappearSymbolEffect { DisappearSymbolEffect() } }

public struct BounceSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.bounce)
    public var up: Self { Self(configuration: configuration.with(\.direction, .up)) }
    public var down: Self { Self(configuration: configuration.with(\.direction, .down)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
}
extension SymbolEffect where Self == BounceSymbolEffect { public static var bounce: BounceSymbolEffect { BounceSymbolEffect() } }

public struct BreatheSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.breathe)
    public var plain: Self { Self(configuration: configuration.with(\.style, .plain)) }
    public var pulse: Self { Self(configuration: configuration.with(\.style, .pulse)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
}
extension SymbolEffect where Self == BreatheSymbolEffect { public static var breathe: BreatheSymbolEffect { BreatheSymbolEffect() } }

public struct PulseSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.pulse)
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
}
extension SymbolEffect where Self == PulseSymbolEffect { public static var pulse: PulseSymbolEffect { PulseSymbolEffect() } }

public struct RotateSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.rotate)
    public var clockwise: Self { Self(configuration: configuration.with(\.direction, .clockwise)) }
    public var counterClockwise: Self { Self(configuration: configuration.with(\.direction, .counterClockwise)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
}
extension SymbolEffect where Self == RotateSymbolEffect { public static var rotate: RotateSymbolEffect { RotateSymbolEffect() } }

public struct ScaleSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.scale)
    public var up: Self { Self(configuration: configuration.with(\.direction, .up)) }
    public var down: Self { Self(configuration: configuration.with(\.direction, .down)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
}
extension SymbolEffect where Self == ScaleSymbolEffect { public static var scale: ScaleSymbolEffect { ScaleSymbolEffect() } }

public struct WiggleSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.wiggle)
    public var clockwise: Self { Self(configuration: configuration.with(\.direction, .clockwise)) }
    public var counterClockwise: Self { Self(configuration: configuration.with(\.direction, .counterClockwise)) }
    public var left: Self { Self(configuration: configuration.with(\.direction, .left)) }
    public var right: Self { Self(configuration: configuration.with(\.direction, .right)) }
    public var up: Self { Self(configuration: configuration.with(\.direction, .up)) }
    public var down: Self { Self(configuration: configuration.with(\.direction, .down)) }
    public var forward: Self { Self(configuration: configuration.with(\.direction, .forward)) }
    public var backward: Self { Self(configuration: configuration.with(\.direction, .backward)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
    public func custom(angle degrees: Double) -> Self { Self(configuration: configuration.with(\.direction, .angle(degrees))) }
}
extension SymbolEffect where Self == WiggleSymbolEffect { public static var wiggle: WiggleSymbolEffect { WiggleSymbolEffect() } }

public struct VariableColorSymbolEffect: SymbolEffect, DiscreteSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.variableColor)
    public var iterative: Self { Self(configuration: configuration.with(\.style, .iterative)) }
    public var cumulative: Self { Self(configuration: configuration.with(\.style, .cumulative)) }
    public var reversing: Self { Self(configuration: configuration.with(\.reverses, true)) }
    public var nonReversing: Self { Self(configuration: configuration.with(\.reverses, false)) }
    public var hideInactiveLayers: Self { Self(configuration: configuration.with(\.hidesInactive, true)) }
    public var dimInactiveLayers: Self { Self(configuration: configuration.with(\.hidesInactive, false)) }
}
extension SymbolEffect where Self == VariableColorSymbolEffect { public static var variableColor: VariableColorSymbolEffect { VariableColorSymbolEffect() } }

public struct ReplaceSymbolEffect: SymbolEffect, ContentTransitionSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.replace)
    public var downUp: Self { Self(configuration: configuration.with(\.style, .downUp)) }
    public var upUp: Self { Self(configuration: configuration.with(\.style, .upUp)) }
    public var offUp: Self { Self(configuration: configuration.with(\.style, .offUp)) }
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
    /// Keeps what two symbols have in common, such as the bell of `bell` and `bell.slash`, and changes only the rest.
    public struct MagicReplace: SymbolEffect, ContentTransitionSymbolEffect, Hashable, Sendable {
        public private(set) var configuration: SymbolEffectConfiguration
    }
    /// Where the two have nothing in common, `fallback` plays.
    public func magic(fallback: ReplaceSymbolEffect) -> MagicReplace { MagicReplace(configuration: fallback.configuration.with(\.isMagic, true)) }
}
extension ReplaceSymbolEffect {
    /// Keeps the parts that two symbols share. The symbols here don't say which these are, so the fallback plays.
    public struct MagicReplace: SymbolEffect, ContentTransitionSymbolEffect, Hashable, Sendable { public let configuration: SymbolEffectConfiguration }
    public func magic(fallback: ReplaceSymbolEffect) -> MagicReplace { MagicReplace(configuration: fallback.configuration) }
}
extension SymbolEffect where Self == ReplaceSymbolEffect { public static var replace: ReplaceSymbolEffect { ReplaceSymbolEffect() } }

public struct AutomaticSymbolEffect: SymbolEffect, ContentTransitionSymbolEffect, TransitionSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.automatic)
}
extension SymbolEffect where Self == AutomaticSymbolEffect { public static var automatic: AutomaticSymbolEffect { AutomaticSymbolEffect() } }

public struct DrawOnSymbolEffect: SymbolEffect, TransitionSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.drawOn)
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
    public var individually: Self { Self(configuration: configuration.with(\.layers, .individually)) }
}
extension SymbolEffect where Self == DrawOnSymbolEffect { public static var drawOn: DrawOnSymbolEffect { DrawOnSymbolEffect() } }

public struct DrawOffSymbolEffect: SymbolEffect, TransitionSymbolEffect, IndefiniteSymbolEffect, Hashable, Sendable {
    public private(set) var configuration = SymbolEffectConfiguration(.drawOff)
    public var byLayer: Self { Self(configuration: configuration.with(\.layers, .byLayer)) }
    public var wholeSymbol: Self { Self(configuration: configuration.with(\.layers, .wholeSymbol)) }
    public var individually: Self { Self(configuration: configuration.with(\.layers, .individually)) }
    public var reversed: Self { Self(configuration: configuration.with(\.reverses, true)) }
    public var nonReversed: Self { Self(configuration: configuration.with(\.reverses, false)) }
}
extension SymbolEffect where Self == DrawOffSymbolEffect { public static var drawOff: DrawOffSymbolEffect { DrawOffSymbolEffect() } }

public struct SymbolEffectOptions: Hashable, Sendable {
    public struct RepeatBehavior: Hashable, Sendable {
        /// How often it plays, or nil for as long as the effect is active.
        public private(set) var count: Int?
        /// Seconds between two plays, or nil to go on without a pause.
        public private(set) var delay: Double?
        public private(set) var isPeriodic = false
        public static var continuous: Self { Self() }
        public static var periodic: Self { Self(isPeriodic: true) }
        public static func periodic(_ count: Int? = nil, delay: Double? = nil) -> Self { Self(count: count, delay: delay, isPeriodic: true) }
    }
    /// 1 is the normal speed.
    public private(set) var speed = 1.0
    /// Nil leaves it to the effect.
    public private(set) var repeats: Bool?
    public private(set) var behavior: RepeatBehavior?

    public static var `default`: Self { Self() }
    public static var repeating: Self { Self().repeating }
    public static var nonRepeating: Self { Self().nonRepeating }
    public static func `repeat`(_ count: Int?) -> Self { Self().repeat(count) }
    public static func `repeat`(_ behavior: RepeatBehavior) -> Self { Self().repeat(behavior) }
    public static func speed(_ speed: Double) -> Self { Self().speed(speed) }

    public var repeating: Self { var copy = self; copy.repeats = true; copy.behavior = nil; return copy }
    public var nonRepeating: Self { var copy = self; copy.repeats = false; copy.behavior = nil; return copy }
    public func `repeat`(_ count: Int?) -> Self { var copy = self; copy.repeats = true; copy.behavior = .periodic(count); return copy }
    public func `repeat`(_ behavior: RepeatBehavior) -> Self { var copy = self; copy.repeats = true; copy.behavior = behavior; return copy }
    public func speed(_ speed: Double) -> Self { var copy = self; copy.speed = speed; return copy }
}

#if canImport(Symbols)
import Foundation

extension SymbolPlay {
    /// `lasts`: it goes on for as long as it is active, if the options don't say how often it plays.
    fileprivate init(_ effect: SymbolEffectConfiguration, _ options: SymbolEffectOptions, lasts: Bool) {
        kind = switch effect.kind {
        case .appear, .automatic, .replace: Self.appear
        case .disappear: Self.disappear
        case .bounce: Self.bounce
        case .breathe: Self.breathe
        case .pulse: Self.pulse
        case .rotate: Self.rotate
        case .scale: Self.scale
        case .wiggle: Self.wiggle
        case .variableColor: Self.variableColor
        case .drawOn: Self.drawOn
        case .drawOff: Self.drawOff
        }
        switch effect.direction {
        case .up: way = 1
        case .down: way = 2
        case .left, .backward: way = 3
        case .right, .forward: way = 4
        case .clockwise: way = 5
        case .counterClockwise: way = 6
        case .angle(let degrees): (way, angle) = (7, degrees)
        case nil: break
        }
        scope = effect.layers == .wholeSymbol ? 1 : effect.layers == .individually ? 2 : 0
        speed = max(options.speed, 0.01)
        count = lasts || options.repeats == true ? 0 : 1
        if let behavior = options.behavior {
            count = behavior.count.map { Int32(clamping: $0) } ?? 0
            // Without a pause, except that a turn has its own way to go on.
            delay = behavior.delay ?? (behavior.isPeriodic || kind == Self.rotate ? -1 : 0)
        }
        if options.repeats == false { count = 1 }
        (plain, cumulative) = (effect.style == .plain, effect.style == .cumulative)
        (reverses, hidesInactive) = (effect.reverses == true, effect.hidesInactive == true)
    }
}
extension SymbolSwap {
    fileprivate init(_ effect: SymbolEffectConfiguration, _ options: SymbolEffectOptions) {
        style = effect.style == .upUp ? 1 : effect.style == .offUp ? 2 : 0
        // Asking for a direction asks for all of the symbol to change.
        keepsCommon = effect.isMagic == true || (effect.style == nil && effect.layers != .wholeSymbol)
        speed = max(options.speed, 0.01)
    }
}
/// Counts the changes of a value.
private struct SymbolEffectCounter<V: Equatable>: ViewModifier {
    let play: SymbolPlay, value: V
    @State private var plays = 0
    func body(content: Content) -> some View {
        content.transformEnvironment(\.symbolPlays) { [play, plays] in var play = play; play.plays = plays; $0.append(play) }.onChange(of: value) { plays += 1 }
    }
}
extension WiggleSymbolEffect {
    public func custom(angle: Angle) -> WiggleSymbolEffect { custom(angle: angle.degrees) }
}
extension View {
    nonisolated public func symbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, isActive: Bool = true) -> some View {
        transformEnvironment(\.symbolPlays) { plays in
            var play = SymbolPlay(effect.configuration, options, lasts: true)
            play.isActive = isActive
            plays.append(play)
        }
    }
    nonisolated public func symbolEffect<T: DiscreteSymbolEffect & SymbolEffect, U: Equatable>(_ effect: T, options: SymbolEffectOptions = .default, value: U) -> some View {
        modifier(SymbolEffectCounter(play: SymbolPlay(effect.configuration, options, lasts: false), value: value))
    }
    nonisolated public func symbolEffectsRemoved(_ isEnabled: Bool = true) -> some View { environment(\.symbolEffectsRemoved, isEnabled) }
}
/// Symbols that come or go. Other views don't change, but here every view in it moves.
@MainActor @preconcurrency public struct SymbolEffectTransition: Transition {
    let effect: SymbolEffectConfiguration
    nonisolated public init<T: TransitionSymbolEffect & SymbolEffect>(effect: T, options: SymbolEffectOptions) { self.effect = effect.configuration }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.opacity(phase.isIdentity ? 1 : 0).scaleEffect(phase.isIdentity ? 1 : effect.direction == .up ? 1.25 : 0.75) }
}
extension Transition where Self == SymbolEffectTransition {
    public static var symbolEffect: SymbolEffectTransition { .init(effect: .automatic, options: .default) }
    public static func symbolEffect<T: TransitionSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default) -> SymbolEffectTransition { .init(effect: effect, options: options) }
}
extension AnyTransition {
    @MainActor public static var symbolEffect: AnyTransition { AnyTransition(SymbolEffectTransition(effect: .automatic, options: .default)) }
    @MainActor public static func symbolEffect<T: TransitionSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default) -> AnyTransition { AnyTransition(SymbolEffectTransition(effect: effect, options: options)) }
}
extension ContentTransition {
    public static var symbolEffect: ContentTransition { .init(kind: .symbol(SymbolSwap())) }
    public static func symbolEffect<T: ContentTransitionSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default) -> ContentTransition { .init(kind: .symbol(SymbolSwap(effect.configuration, options))) }
}
#endif

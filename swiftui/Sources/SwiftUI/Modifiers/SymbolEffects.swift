#if canImport(Symbols)
import Foundation

/// Moves the whole symbol, whichever of its layers the effect asks for. How far and how fast are estimates.
private struct SymbolMotion: AnimatableModifier {
    let effect: SymbolEffectConfiguration
    /// Grows by one with each play.
    var animatableData: Double
    func body(content: Content) -> some View {
        let turn = animatableData - animatableData.rounded(.down), wave = sin(turn * .pi)
        var scale = 1.0, opacity = 1.0, angle = 0.0, shift = CGSize.zero
        let _ = {
            switch effect.kind {
            case .bounce: scale = 1 + (effect.direction == .down ? -0.15 : 0.2) * sin(turn * 2 * .pi) * (1 - turn)
            case .breathe: scale = 1 + 0.1 * wave; if effect.style == .pulse { opacity = 1 - 0.4 * wave }
            case .pulse, .variableColor: opacity = 1 - 0.65 * wave
            case .rotate: angle = 360 * turn * (effect.direction == .counterClockwise ? -1 : 1)
            case .wiggle:
                let swing = sin(turn * 4 * .pi) * (1 - turn)
                switch effect.direction {
                case .up, .down: shift.height = 3 * swing
                case .left, .right, .forward, .backward: shift.width = 3 * swing
                default: angle = 12 * swing
                }
            default: break
            }
        }()
        content.rotationEffect(.degrees(angle)).scaleEffect(scale).opacity(opacity).offset(shift)
    }
}
private struct SymbolEffectPlayer: ViewModifier {
    let effect: SymbolEffectConfiguration, options: SymbolEffectOptions, plays: Int, isActive: Bool
    private var duration: Double {
        let base = switch effect.kind { case .rotate: 1.2; case .breathe, .pulse, .variableColor: 1.4; default: 0.6 }
        return base / max(options.speed, 0.01)
    }
    func body(content: Content) -> some View {
        switch effect.kind {
        // These change the symbol for as long as they are active.
        case .appear: content.opacity(isActive ? 1 : 0).scaleEffect(isActive ? 1 : 0.5).animation(.smooth, value: isActive)
        case .disappear: content.opacity(isActive ? 0 : 1).scaleEffect(isActive ? 0.5 : 1).animation(.smooth, value: isActive)
        case .scale: content.scaleEffect(isActive ? (effect.direction == .down ? 0.8 : 1.2) : 1).animation(.smooth, value: isActive)
        default:
            let play = Animation.linear(duration: duration), times = options.behavior?.count ?? 1
            content.modifier(SymbolMotion(effect: effect, animatableData: Double(plays * max(times, 1))))
                .animation(.linear(duration: duration * Double(max(times, 1))), value: plays)
                .modifier(SymbolMotion(effect: effect, animatableData: isActive ? 1 : 0))
                .animation(!isActive ? .linear(duration: 0) : options.repeats == false ? play : play.repeatForever(autoreverses: false), value: isActive)
        }
    }
}
/// Counts the changes of a value.
private struct SymbolEffectCounter<V: Equatable>: ViewModifier {
    let effect: SymbolEffectConfiguration, options: SymbolEffectOptions, value: V
    @State private var plays = 0
    @Environment(\.symbolEffectsRemoved) private var isRemoved
    func body(content: Content) -> some View {
        content.modifier(SymbolEffectPlayer(effect: effect, options: options, plays: plays, isActive: false)).onChange(of: value) { if !isRemoved { plays += 1 } }
    }
}
private struct SymbolEffectSwitch: ViewModifier {
    let effect: SymbolEffectConfiguration, options: SymbolEffectOptions, isActive: Bool
    @State private var hasStarted = false
    @Environment(\.symbolEffectsRemoved) private var isRemoved
    func body(content: Content) -> some View {
        content.modifier(SymbolEffectPlayer(effect: effect, options: options, plays: 0, isActive: hasStarted && isActive && !isRemoved)).onAppear { hasStarted = true }
    }
}
extension WiggleSymbolEffect {
    public func custom(angle: Angle) -> WiggleSymbolEffect { custom(angle: angle.degrees) }
}
private struct EffectsRemovedKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { fileprivate var symbolEffectsRemoved: Bool { get { self[EffectsRemovedKey.self] } set { self[EffectsRemovedKey.self] = newValue } } }
extension View {
    nonisolated public func symbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, isActive: Bool = true) -> some View {
        modifier(SymbolEffectSwitch(effect: effect.configuration, options: options, isActive: isActive))
    }
    nonisolated public func symbolEffect<T: DiscreteSymbolEffect & SymbolEffect, U: Equatable>(_ effect: T, options: SymbolEffectOptions = .default, value: U) -> some View {
        modifier(SymbolEffectCounter(effect: effect.configuration, options: options, value: value))
    }
    nonisolated public func symbolEffectsRemoved(_ isEnabled: Bool = true) -> some View { environment(\.symbolEffectsRemoved, isEnabled) }
}
/// Symbols that come or go. Other views don't change, but here every view in it moves.
@MainActor @preconcurrency public struct SymbolEffectTransition: Transition {
    let effect: SymbolEffectConfiguration
    nonisolated public init<T: TransitionSymbolEffect & SymbolEffect>(effect: T, options: SymbolEffectOptions) { self.effect = effect.configuration }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.opacity(phase.isIdentity ? 1 : 0).scaleEffect(phase.isIdentity ? 1 : 0.5) }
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
    /// The new symbol replaces the old one at once.
    public static var symbolEffect: ContentTransition { .identity }
    public static func symbolEffect<T: ContentTransitionSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default) -> ContentTransition { .identity }
}
#endif

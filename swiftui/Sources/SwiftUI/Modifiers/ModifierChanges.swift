import Foundation

/// Modifiers around others, which a transition can stop anywhere on its way if it can do so with those inside.
protocol MovingInside {
    func moving(to end: Any) -> ((Double) -> any ViewModifier)?
    /// What they make of the animation of a change
    func change(_ animation: Animation?) -> Animation?
}
/// The modifier from one state to another, 0 to 1, if it has animatable data.
func moving<M: ViewModifier>(_ from: M, to end: Any) -> ((Double) -> M)? {
    if let inside = from as? any MovingInside { return inside.moving(to: end).map { way in { way($0) as! M } } }
    func plain<A: Animatable>(_ from: A) -> ((Double) -> M)? {
        guard A.AnimatableData.self != EmptyAnimatableData.self, let to = end as? A else { return nil }
        return { part in
            var value = from, way = to.animatableData - from.animatableData
            way.scale(by: part)
            value.animatableData += way
            return value as! M
        }
    }
    return (from as? any Animatable).flatMap { plain($0) }
}

// Modifiers made from other modifiers, and those that SwiftUI's own methods return.

/// Animates what the modifier does, and not the view that it changes.
public struct _TransactionModifier<Base: ViewModifier>: ViewModifier, MovingInside {
    var base: Base
    let transform: (inout Transaction) -> Void
    public func body(content: Content) -> some View { content.transaction(transform) { $0.modifier(base) } }
    func moving(to end: Any) -> ((Double) -> any ViewModifier)? {
        guard let end = end as? Self, let way = SwiftUI.moving(base, to: end.base) else { return nil }
        // The transition has the animation already.
        return { var copy = self; copy.base = way($0); return copy }
    }
    func change(_ animation: Animation?) -> Animation? {
        var transaction = Transaction(animation: animation)
        transform(&transaction)
        let own = transaction.disablesAnimations ? nil : transaction.animation
        return (base as? any MovingInside)?.change(own) ?? own
    }
}
public struct _ConcatModifier<First: ViewModifier, Second: ViewModifier>: ViewModifier, MovingInside {
    var first: First, second: Second
    public func body(content: Content) -> some View { content.modifier(first).modifier(second) }
    func moving(to end: Any) -> ((Double) -> any ViewModifier)? {
        guard let end = end as? Self else { return nil }
        let (one, two) = (SwiftUI.moving(first, to: end.first), SwiftUI.moving(second, to: end.second))
        guard one != nil || two != nil else { return nil }
        return { part in Self(first: one?(part) ?? (part < 1 ? first : end.first), second: two?(part) ?? (part < 1 ? second : end.second)) }
    }
    func change(_ animation: Animation?) -> Animation? {
        let own = (second as? any MovingInside).map { $0.change(animation) } ?? animation
        return (first as? any MovingInside).map { $0.change(own) } ?? own
    }
}
extension ViewModifier {
    nonisolated public func transaction(_ transform: @escaping (inout Transaction) -> Void) -> some ViewModifier { _TransactionModifier(base: self, transform: transform) }
    nonisolated public func animation(_ animation: Animation?) -> some ViewModifier { transaction { $0.animation = animation } }
    nonisolated public func concat<T: ViewModifier>(_ modifier: T) -> _ConcatModifier<Self, T> { _ConcatModifier(first: self, second: modifier) }
}

public struct _ScaleEffect: ViewModifier, Animatable, Equatable, Sendable {
    public var scale: CGSize, anchor: UnitPoint
    nonisolated public init(scale: CGSize, anchor: UnitPoint = .center) { (self.scale, self.anchor) = (scale, anchor) }
    public func body(content: Content) -> some View { content.scaleEffect(scale, anchor: anchor) }
}
public struct _OffsetEffect: ViewModifier, Animatable, Equatable, Sendable {
    public var offset: CGSize
    nonisolated public init(offset: CGSize) { self.offset = offset }
    public func body(content: Content) -> some View { content.offset(offset) }
}
public struct _RotationEffect: ViewModifier, Animatable, Equatable, Sendable {
    public var angle: Angle, anchor: UnitPoint
    nonisolated public init(angle: Angle, anchor: UnitPoint = .center) { (self.angle, self.anchor) = (angle, anchor) }
    public func body(content: Content) -> some View { content.rotationEffect(angle, anchor: anchor) }
}
public struct _OpacityEffect: ViewModifier, Animatable, Equatable, Sendable {
    public var opacity: Double
    nonisolated public init(opacity: Double) { self.opacity = opacity }
    public func body(content: Content) -> some View { content.opacity(opacity) }
}
public struct _AppearanceActionModifier: ViewModifier {
    public var appear: (() -> Void)?, disappear: (() -> Void)?
    nonisolated public init(appear: (() -> Void)? = nil, disappear: (() -> Void)? = nil) { (self.appear, self.disappear) = (appear, disappear) }
    public func body(content: Content) -> some View { content.onAppear(perform: appear).onDisappear(perform: disappear) }
}
/// Marks views in Xcode's previews.
public struct _IdentifiedModifier<ID: Hashable>: ViewModifier {
    public var identifier: ID
    nonisolated public init(identifier: ID) { self.identifier = identifier }
    public func body(content: Content) -> some View { content }
}
public struct __DesignTimeSelectionIdentifier: Hashable, Sendable {
    nonisolated public init(_ identifier: String) {}
}

private struct PressStyle: ButtonStyle {
    let pressing: ((Bool) -> Void)?
    func makeBody(configuration: Configuration) -> some View { configuration.label.onChange(of: configuration.isPressed) { pressing?($1) } }
}
extension View {
    /// Behaves as a button without looking like one.
    nonisolated public func _onButtonGesture(pressing: ((Bool) -> Void)? = nil, perform action: @escaping () -> Void) -> some View { ButtonGesture(content: self, pressing: pressing, action: action) }
}
private struct ButtonGesture<Content: View>: View {
    let content: Content, pressing: ((Bool) -> Void)?, action: () -> Void
    var body: some View { Button(action: action) { content }.buttonStyle(PressStyle(pressing: pressing)) }
}

private struct BackgroundMaterialKey: EnvironmentKey { static var defaultValue: Material? { nil } }
extension EnvironmentValues {
    /// Kept for the app to read. Our colors don't blend with materials differently.
    public var backgroundMaterial: Material? { get { self[BackgroundMaterialKey.self] } set { self[BackgroundMaterialKey.self] = newValue } }
}

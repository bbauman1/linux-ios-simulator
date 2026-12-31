import Foundation

/// A transition of our own, which becomes the parts that the drawing side plays.
protocol KnownTransition { nonisolated var erased: AnyTransition { get } }

public struct IdentityTransition: Transition, KnownTransition {
    nonisolated public init() {}
    nonisolated var erased: AnyTransition { .identity }
    public func body(content: Content, phase: TransitionPhase) -> some View { content }
}
public struct OpacityTransition: Transition, KnownTransition {
    nonisolated public init() {}
    nonisolated var erased: AnyTransition { .opacity }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.opacity(phase.isIdentity ? 1 : 0) }
}
public struct ScaleTransition: Transition, KnownTransition {
    nonisolated(unsafe) public var scale: Double, anchor: UnitPoint
    nonisolated public init(_ scale: Double, anchor: UnitPoint = .center) { (self.scale, self.anchor) = (scale, anchor) }
    nonisolated var erased: AnyTransition { .scale(scale: scale, anchor: anchor) }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.scaleEffect(phase.isIdentity ? 1 : scale, anchor: anchor) }
}
public struct OffsetTransition: Transition, KnownTransition {
    nonisolated(unsafe) public var offset: CGSize
    nonisolated public init(_ offset: CGSize) { self.offset = offset }
    nonisolated var erased: AnyTransition { .offset(offset) }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.offset(phase.isIdentity ? .zero : offset) }
}
public struct MoveTransition: Transition, KnownTransition {
    nonisolated(unsafe) public var edge: Edge
    nonisolated public init(edge: Edge) { self.edge = edge }
    nonisolated var erased: AnyTransition { .move(edge: edge) }
    public func body(content: Content, phase: TransitionPhase) -> some View {
        content.visualEffect { [edge] view, space in
            let part: CGFloat = phase.isIdentity ? 0 : edge == .top || edge == .leading ? -1 : 1
            return view.offset(x: edge == .leading || edge == .trailing ? space.size.width * part : 0, y: edge == .top || edge == .bottom ? space.size.height * part : 0)
        }
    }
}
public struct PushTransition: Transition, KnownTransition {
    nonisolated(unsafe) public var edge: Edge
    nonisolated public init(edge: Edge) { self.edge = edge }
    nonisolated var erased: AnyTransition { .push(from: edge) }
    private var opposite: Edge { switch edge { case .top: .bottom; case .bottom: .top; case .leading: .trailing; case .trailing: .leading } }
    public func body(content: Content, phase: TransitionPhase) -> some View { MoveTransition(edge: phase == .didDisappear ? opposite : edge).apply(content: content, phase: phase).opacity(phase.isIdentity ? 1 : 0) }
}
public struct SlideTransition: Transition, KnownTransition {
    nonisolated public init() {}
    nonisolated var erased: AnyTransition { .slide }
    public func body(content: Content, phase: TransitionPhase) -> some View { MoveTransition(edge: phase == .didDisappear ? .trailing : .leading).apply(content: content, phase: phase) }
}
public struct BlurReplaceTransition: Transition, KnownTransition {
    public struct Configuration: Equatable, Sendable {
        let name: String
        public static let downUp = Self(name: "downUp"), upUp = Self(name: "upUp")
    }
    nonisolated(unsafe) public var configuration: Configuration
    nonisolated public init(configuration: Configuration) { self.configuration = configuration }
    nonisolated var erased: AnyTransition { .blurReplace }
    public func body(content: Content, phase: TransitionPhase) -> some View { content.blur(radius: phase.isIdentity ? 0 : 8).scaleEffect(phase.isIdentity ? 1 : 0.95).opacity(phase.isIdentity ? 1 : 0) }
}
public struct AsymmetricTransition<Insertion: Transition, Removal: Transition>: Transition, KnownTransition {
    nonisolated(unsafe) public var insertion: Insertion, removal: Removal
    nonisolated public init(insertion: Insertion, removal: Removal) { (self.insertion, self.removal) = (insertion, removal) }
    nonisolated var erased: AnyTransition { .asymmetric(insertion: AnyTransition(insertion), removal: AnyTransition(removal)) }
    public func body(content: Content, phase: TransitionPhase) -> some View {
        if phase == .didDisappear { removal.apply(content: content, phase: phase) } else { insertion.apply(content: content, phase: phase) }
    }
}
struct CombinedTransition<First: Transition, Second: Transition>: Transition, KnownTransition {
    nonisolated(unsafe) let first: First, second: Second
    nonisolated init(first: First, second: Second) { (self.first, self.second) = (first, second) }
    nonisolated var erased: AnyTransition { AnyTransition(first).combined(with: AnyTransition(second)) }
    func body(content: Content, phase: TransitionPhase) -> some View { second.apply(content: first.apply(content: content, phase: phase), phase: phase) }
}
struct AnimatedTransition<Base: Transition>: Transition, KnownTransition {
    nonisolated(unsafe) let base: Base, animation: Animation?
    nonisolated init(base: Base, animation: Animation?) { (self.base, self.animation) = (base, animation) }
    nonisolated var erased: AnyTransition { AnyTransition(base).animation(animation) }
    func body(content: Content, phase: TransitionPhase) -> some View { base.apply(content: content, phase: phase).animation(animation, value: phase) }
}
extension Transition {
    nonisolated public func combined<T: Transition>(with other: T) -> some Transition { CombinedTransition(first: self, second: other) }
    nonisolated public func animation(_ animation: Animation?) -> some Transition { AnimatedTransition(base: self, animation: animation) }
    public func apply<V: View>(content: V, phase: TransitionPhase) -> some View { body(content: PlaceholderContentView(view: AnyView(content)), phase: phase) }
}
extension Transition where Self == IdentityTransition { nonisolated public static var identity: Self { .init() } }
extension Transition where Self == OpacityTransition { nonisolated public static var opacity: Self { .init() } }
extension Transition where Self == ScaleTransition {
    nonisolated public static var scale: Self { .init(0) }
    nonisolated public static func scale(_ scale: Double, anchor: UnitPoint = .center) -> Self { .init(scale, anchor: anchor) }
}
extension Transition where Self == OffsetTransition {
    nonisolated public static func offset(_ offset: CGSize) -> Self { .init(offset) }
    nonisolated public static func offset(x: CGFloat = 0, y: CGFloat = 0) -> Self { .init(CGSize(width: x, height: y)) }
}
extension Transition where Self == MoveTransition { nonisolated public static func move(edge: Edge) -> Self { .init(edge: edge) } }
extension Transition where Self == PushTransition { nonisolated public static func push(from edge: Edge) -> Self { .init(edge: edge) } }
extension Transition where Self == SlideTransition { nonisolated public static var slide: Self { .init() } }
extension Transition where Self == BlurReplaceTransition {
    nonisolated public static var blurReplace: Self { .init(configuration: .downUp) }
    nonisolated public static func blurReplace(_ configuration: BlurReplaceTransition.Configuration = .downUp) -> Self { .init(configuration: configuration) }
}

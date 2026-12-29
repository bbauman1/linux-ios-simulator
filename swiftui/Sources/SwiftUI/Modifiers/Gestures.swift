import Foundation

/// A drag as the host sees it, in window coordinates.
struct DragPoint { var start: CGPoint, location: CGPoint, velocity: CGSize, time: Date }
struct DragHandler {
    var minimumDistance: CGFloat
    var changed: (_ drag: DragPoint, _ origin: CGPoint) -> Void
    var ended: (_ drag: DragPoint, _ origin: CGPoint) -> Void
    var cancelled: () -> Void
}
/// Where a gesture puts its handlers.
@MainActor public final class _GestureTarget {
    let interaction: Interaction
    init(_ interaction: Interaction) { self.interaction = interaction }
}
/// What happens as a gesture proceeds. `finished` also runs when it is cancelled.
@MainActor public struct _GestureActions<Value> {
    var changed: (Value) -> Void = { _ in }, ended: (Value) -> Void = { _ in }, finished: () -> Void = {}
}
@MainActor @preconcurrency public protocol Gesture<Value> {
    associatedtype Value
    func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>)
}
public struct _GestureStep<Base: Gesture>: Gesture {
    public typealias Value = Base.Value
    let base: Base, extend: (inout _GestureActions<Value>) -> Void
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        var actions = actions
        extend(&actions)
        base._install(target, actions)
    }
}
extension Gesture {
    public func onChanged(_ action: @escaping (Value) -> Void) -> _GestureStep<Self> {
        _GestureStep(base: self) { actions in let next = actions.changed; actions.changed = { action($0); next($0) } }
    }
    public func onEnded(_ action: @escaping (Value) -> Void) -> _GestureStep<Self> {
        _GestureStep(base: self) { actions in let next = actions.ended; actions.ended = { action($0); next($0) } }
    }
    /// Changes the state while the gesture lasts. It goes back to its first value afterwards.
    public func updating<State>(_ state: GestureState<State>, body: @escaping (Value, inout State, inout Transaction) -> Void) -> _GestureStep<Self> {
        _GestureStep(base: self) { actions in
            let (changed, finished) = (actions.changed, actions.finished)
            actions.changed = { value in
                var current = state.wrappedValue, transaction = Transaction.current
                body(value, &current, &transaction)
                withTransaction(transaction) { state.set(current) }
                changed(value)
            }
            actions.finished = { withTransaction(state.reset) { state.set(state.initial) }; finished() }
        }
    }
}

@propertyWrapper public struct GestureState<Value>: DynamicProperty {
    let initial: Value, reset: Transaction
    private var state: State<Value>
    public init(wrappedValue: Value) { self.init(wrappedValue: wrappedValue, resetTransaction: Transaction()) }
    public init(initialValue: Value) { self.init(wrappedValue: initialValue) }
    public init(wrappedValue: Value, resetTransaction: Transaction) { (initial, reset, state) = (wrappedValue, resetTransaction, State(wrappedValue: wrappedValue)) }
    public var wrappedValue: Value { state.wrappedValue }
    public var projectedValue: GestureState<Value> { self }
    func set(_ value: Value) { state.wrappedValue = value }
}
extension GestureState where Value: ExpressibleByNilLiteral { public init() { self.init(wrappedValue: nil) } }

public struct TapGesture: Gesture {
    public typealias Value = Void
    public var count: Int
    nonisolated public init(count: Int = 1) { self.count = count }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Void>) {
        target.interaction.tapCount = count
        target.interaction.onTap = { actions.ended(()); actions.finished() }
    }
}
public struct LongPressGesture: Gesture {
    public typealias Value = Bool
    public var minimumDuration: Double, maximumDistance: CGFloat
    nonisolated public init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10) { (self.minimumDuration, self.maximumDistance) = (minimumDuration, maximumDistance) }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Bool>) {
        target.interaction.longPressDuration = minimumDuration
        target.interaction.onPress = { if $0 { actions.changed(true) } else { actions.finished() } }
        target.interaction.onLongPress = { actions.ended(true) }
    }
}
public struct DragGesture: Gesture {
    public struct Value: Equatable, Sendable {
        public var time: Date, location: CGPoint, startLocation: CGPoint, velocity: CGSize
        public var translation: CGSize { CGSize(width: location.x - startLocation.x, height: location.y - startLocation.y) }
        /// Where the finger would come to rest, with the deceleration of a scroll view.
        public var predictedEndTranslation: CGSize { CGSize(width: translation.width + Deceleration.distance(velocity.width), height: translation.height + Deceleration.distance(velocity.height)) }
        public var predictedEndLocation: CGPoint { CGPoint(x: startLocation.x + predictedEndTranslation.width, y: startLocation.y + predictedEndTranslation.height) }
    }
    public var minimumDistance: CGFloat, coordinateSpace: CoordinateSpace
    nonisolated public init(minimumDistance: CGFloat = 10, coordinateSpace: CoordinateSpace = .local) { (self.minimumDistance, self.coordinateSpace) = (minimumDistance, coordinateSpace) }
    nonisolated public init(minimumDistance: CGFloat = 10, coordinateSpace: some CoordinateSpaceProtocol) { self.init(minimumDistance: minimumDistance, coordinateSpace: coordinateSpace.coordinateSpace) }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        func value(_ drag: DragPoint, _ origin: CGPoint) -> Value {
            // Named spaces count from the view for now, which leaves translations right.
            let origin = coordinateSpace == .global ? .zero : origin
            return Value(time: drag.time, location: drag.location - origin, startLocation: drag.start - origin, velocity: drag.velocity)
        }
        target.interaction.drag = DragHandler(minimumDistance: minimumDistance, changed: { actions.changed(value($0, $1)) },
                                              ended: { actions.ended(value($0, $1)); actions.finished() }, cancelled: actions.finished)
    }
}
public struct GestureMask: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let none: Self = [], gesture = Self(rawValue: 1), subviews = Self(rawValue: 2), all: Self = [.gesture, .subviews]
}
extension View {
    /// Gestures on views inside win over those outside.
    public func gesture<G: Gesture>(_ gesture: G, isEnabled: Bool = true) -> some View { interactive { if isEnabled { gesture._install(_GestureTarget($0), .init()) } } }
    /// Turning off only the gestures of the views inside is not supported yet.
    public func gesture<G: Gesture>(_ gesture: G, including mask: GestureMask) -> some View { self.gesture(gesture, isEnabled: mask.contains(.gesture)) }
    public func simultaneousGesture<G: Gesture>(_ gesture: G, including mask: GestureMask) -> some View { self.gesture(gesture, including: mask) }
    public func highPriorityGesture<G: Gesture>(_ gesture: G, including mask: GestureMask) -> some View { self.gesture(gesture, including: mask) }
    public func gesture<G: Gesture>(_ gesture: G?) -> some View { interactive { gesture?._install(_GestureTarget($0), .init()) } }
    public func simultaneousGesture<G: Gesture>(_ gesture: G) -> some View { self.gesture(gesture) }
    public func highPriorityGesture<G: Gesture>(_ gesture: G) -> some View { self.gesture(gesture) }
}

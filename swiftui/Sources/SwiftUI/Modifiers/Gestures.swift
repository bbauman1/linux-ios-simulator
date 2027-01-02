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
    associatedtype Body: Gesture
    var body: Body { get }
    func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>)
}
extension Gesture where Body == Never { public var body: Never { fatalError("\(Self.self) has no body") } }
/// An app's own gesture, made from others.
extension Gesture where Value == Body.Value {
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) { body._install(target, actions) }
}
extension Never: Gesture {
    public typealias Value = Never
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Never>) {}
}
extension Optional: Gesture where Wrapped: Gesture {
    public typealias Value = Wrapped.Value
    public typealias Body = Never
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Wrapped.Value>) { self?._install(target, actions) }
}
/// Keeps the state that an app's own gestures have, also of those inside other gestures.
private struct GestureBox<G: Gesture>: DynamicPropertyBox { var gesture: G }
private struct GestureView<Content: View, G: Gesture>: View {
    let content: Content
    var box: GestureBox<G>
    let isEnabled: Bool, configure: @MainActor (Interaction) -> Void
    /// Whether the gestures of the views inside are turned off.
    var mutesInside = false
    init(content: Content, box: GestureBox<G>, isEnabled: Bool, mutesInside: Bool = false, configure: @escaping @MainActor (Interaction) -> Void) {
        (self.content, self.box, self.isEnabled, self.mutesInside, self.configure) = (content, box, isEnabled, mutesInside, configure)
    }
    var body: some View { content.interactive { $0.mutesInside = mutesInside; if isEnabled { configure($0); box.gesture._install(_GestureTarget($0), .init()) } } }
}
public struct _GestureStep<Base: Gesture>: Gesture {
    public typealias Body = Never
    public typealias Value = Base.Value
    let base: Base, extend: (inout _GestureActions<Value>) -> Void
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        var actions = actions
        extend(&actions)
        base._install(target, actions)
    }
}
/// Packages name what `onChanged` and `onEnded` return.
public typealias _ChangedGesture<Base: Gesture> = _GestureStep<Base>
public typealias _EndedGesture<Base: Gesture> = _GestureStep<Base>
extension Gesture {
    public func onChanged(_ action: @escaping (Value) -> Void) -> _GestureStep<Self> {
        _GestureStep(base: self) { actions in let next = actions.changed; actions.changed = { action($0); next($0) } }
    }
    public func onEnded(_ action: @escaping (Value) -> Void) -> _GestureStep<Self> {
        _GestureStep(base: self) { actions in let next = actions.ended; actions.ended = { action($0); next($0) } }
    }
    /// Changes the state while the gesture lasts. It goes back to its first value afterwards.
    public func updating<State>(_ state: GestureState<State>, body: @escaping (Value, inout State, inout Transaction) -> Void) -> GestureStateGesture<Self, State> { GestureStateGesture(base: self, state: state, body: body) }
}
public struct GestureStateGesture<Base: Gesture, State>: Gesture {
    public typealias Value = Base.Value
    public typealias Body = Never
    public var base: Base
    /// Boxed, because the state belongs to the view. An app's own gesture gets storage for each state that it has as a property.
    private struct Held { var state: GestureState<State> }
    private var held: [Held]
    public var state: GestureState<State> { get { held[0].state } set { held[0].state = newValue } }
    public var body: (Value, inout State, inout Transaction) -> Void
    nonisolated public init(base: Base, state: GestureState<State>, body: @escaping (Value, inout State, inout Transaction) -> Void) { (self.base, held, self.body) = (base, [Held(state: state)], body) }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        var actions = actions
        let (changed, finished) = (actions.changed, actions.finished), state = state, body = body
        actions.changed = { value in
            var current = state.wrappedValue, transaction = Transaction.current
            body(value, &current, &transaction)
            withTransaction(transaction) { state.set(current) }
            changed(value)
        }
        actions.finished = { state.goBack(); finished() }
        base._install(target, actions)
    }
}

@propertyWrapper public struct GestureState<Value>: DynamicProperty {
    let initial: Value, reset: Transaction
    private var onReset: ((Value, inout Transaction) -> Void)?
    private var state: State<Value>
    public init(wrappedValue: Value) { self.init(wrappedValue: wrappedValue, resetTransaction: Transaction()) }
    public init(initialValue: Value) { self.init(wrappedValue: initialValue) }
    public init(wrappedValue: Value, resetTransaction: Transaction) { (initial, reset, state) = (wrappedValue, resetTransaction, State(wrappedValue: wrappedValue)) }
    /// `reset` gets the last value when the gesture ends, and can change how the state goes back.
    public init(wrappedValue: Value, reset: @escaping (Value, inout Transaction) -> Void) { self.init(wrappedValue: wrappedValue); onReset = reset }
    public init(initialValue: Value, reset: @escaping (Value, inout Transaction) -> Void) { self.init(wrappedValue: initialValue, reset: reset) }
    public init(initialValue: Value, resetTransaction: Transaction) { self.init(wrappedValue: initialValue, resetTransaction: resetTransaction) }
    func goBack() {
        var transaction = reset
        onReset?(state.wrappedValue, &transaction)
        withTransaction(transaction) { set(initial) }
    }
    public var wrappedValue: Value { state.wrappedValue }
    public var projectedValue: GestureState<Value> { self }
    func set(_ value: Value) { state.wrappedValue = value }
}
extension GestureState where Value: ExpressibleByNilLiteral {
    public init() { self.init(wrappedValue: nil) }
    public init(resetTransaction: Transaction) { self.init(wrappedValue: nil, resetTransaction: resetTransaction) }
    public init(reset: @escaping (Value, inout Transaction) -> Void) { self.init(wrappedValue: nil, reset: reset) }
}

public struct TapGesture: Gesture {
    public typealias Body = Never
    public typealias Value = Void
    public var count: Int
    nonisolated public init(count: Int = 1) { self.count = count }
    /// False for a gesture that waits for pencils or pointers only.
    var hearsFingers = true
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Void>) {
        guard hearsFingers else { return }
        target.interaction.tapCount = count
        target.interaction.onTap = { actions.ended(()); actions.finished() }
    }
}
/// A tap that says where it was.
public struct SpatialTapGesture: Gesture {
    public typealias Body = Never
    public struct Value: Equatable, Sendable { public var location: CGPoint }
    public var count: Int, coordinateSpace: CoordinateSpace
    nonisolated public init(count: Int = 1, coordinateSpace: CoordinateSpace = .local) { (self.count, self.coordinateSpace) = (count, coordinateSpace) }
    nonisolated public init(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol) { self.init(count: count, coordinateSpace: coordinateSpace.coordinateSpace) }
    var hearsFingers = true
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        guard hearsFingers else { return }
        let space = coordinateSpace
        target.interaction.tapCount = count
        target.interaction.onTap = { [weak interaction = target.interaction] in
            // Without a finger, as in VoiceOver, there is no place.
            let place = interaction.flatMap { own in own.tapPlace.map { $0.window - own.start(of: space, $0.window - $0.view) } }
            actions.ended(Value(location: place ?? .zero)); actions.finished()
        }
    }
}
public struct LongPressGesture: Gesture {
    public typealias Body = Never
    public typealias Value = Bool
    public var minimumDuration: Double, maximumDistance: CGFloat
    nonisolated public init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10) { (self.minimumDuration, self.maximumDistance) = (minimumDuration, maximumDistance) }
    var hearsFingers = true
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Bool>) {
        guard hearsFingers else { return }
        (target.interaction.longPressDuration, target.interaction.longPressDistance) = (minimumDuration, maximumDistance)
        target.interaction.onPress = { if $0 { actions.changed(true) } else { actions.finished() } }
        target.interaction.onLongPress = { actions.ended(true) }
    }
}
public struct DragGesture: Gesture {
    public typealias Body = Never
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
    var hearsFingers = true
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        guard hearsFingers else { return }
        // Weak, since the interaction holds the handler.
        weak var interaction = target.interaction
        func value(_ drag: DragPoint, _ origin: CGPoint) -> Value {
            let origin = interaction?.start(of: coordinateSpace, origin) ?? origin
            return Value(time: drag.time, location: drag.location - origin, startLocation: drag.start - origin, velocity: drag.velocity)
        }
        target.interaction.drag = DragHandler(minimumDistance: minimumDistance, changed: { actions.changed(value($0, $1)) },
                                              ended: { actions.ended(value($0, $1)); actions.finished() }, cancelled: actions.finished)
    }
}
/// Two gestures, where the second starts only after the first has succeeded. A long press can come
/// before a drag. Other pairs run without waiting for each other.
public struct SequenceGesture<First: Gesture, Second: Gesture>: Gesture {
    public typealias Body = Never
    public enum Value { case first(First.Value), second(First.Value, Second.Value?) }
    public var first: First, second: Second
    nonisolated public init(_ first: First, _ second: Second) { (self.first, self.second) = (first, second) }
    private final class Progress { var first: First.Value? }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        let progress = Progress()
        first._install(target, .init(changed: { if progress.first == nil { actions.changed(.first($0)) } },
                                     ended: { progress.first = $0; actions.changed(.second($0, nil)) },
                                     finished: { if progress.first == nil { actions.finished() } }))
        second._install(target, .init(changed: { if let first = progress.first { actions.changed(.second(first, $0)) } },
                                      ended: { if let first = progress.first { actions.ended(.second(first, $0)) } },
                                      finished: { progress.first = nil; actions.finished() }))
        if target.interaction.onLongPress != nil { target.interaction.endOfPress = { progress.first = nil; actions.finished() } }
    }
}
extension SequenceGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}
public struct SimultaneousGesture<First: Gesture, Second: Gesture>: Gesture {
    public typealias Body = Never
    public struct Value { public var first: First.Value?, second: Second.Value? }
    public var first: First, second: Second
    nonisolated public init(_ first: First, _ second: Second) { (self.first, self.second) = (first, second) }
    private final class Progress { var value = Value(), first = false, second = false }
    /// Each change tells the latest of both. The end comes once neither gesture is going on.
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        let now = Progress()
        func finish() {
            guard !now.first, !now.second else { return }
            now.value = Value()
            actions.finished()
        }
        func end() { if !now.first, !now.second { actions.ended(now.value) } }
        target.interaction.joinTaps(waits: false) {
        first._install(target, .init(changed: { now.first = true; now.value.first = $0; actions.changed(now.value) },
                                     ended: { now.first = false; now.value.first = $0; end() }, finished: { now.first = false; finish() }))
        } then: {
        second._install(target, .init(changed: { now.second = true; now.value.second = $0; actions.changed(now.value) },
                                      ended: { now.second = false; now.value.second = $0; end() }, finished: { now.second = false; finish() }))
        }
    }
}
extension Interaction {
    /// Installs two gestures. When both are taps, the one with fewer taps goes to `fewerTaps`, and where both need as many, the later one
    /// wins (`waits`) or both run.
    func joinTaps(waits: Bool, _ one: () -> Void, then other: () -> Void) {
        one()
        guard let tap = onTap else { return other() }
        let count = tapCount, fewer = fewerTaps
        (onTap, tapCount, fewerTaps) = (nil, 1, [])
        other()
        guard let new = onTap else { (onTap, tapCount, fewerTaps) = (tap, count, fewer); return }
        if count == tapCount {
            if !waits { onTap = { tap(); new() } }
        } else if count < tapCount {
            fewerTaps += fewer + [(count, waits, tap)]
        } else if !waits {
            fewerTaps = fewer + fewerTaps + [(tapCount, false, new)]
            (onTap, tapCount) = (tap, count)
        }
    }
}
public struct ExclusiveGesture<First: Gesture, Second: Gesture>: Gesture {
    public typealias Body = Never
    public enum Value { case first(First.Value), second(Second.Value) }
    public var first: First, second: Second
    nonisolated public init(_ first: First, _ second: Second) { (self.first, self.second) = (first, second) }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        target.interaction.joinTaps(waits: true) {
            second._install(target, .init(changed: { actions.changed(.second($0)) }, ended: { actions.ended(.second($0)) }, finished: actions.finished))
        } then: {
            first._install(target, .init(changed: { actions.changed(.first($0)) }, ended: { actions.ended(.first($0)) }, finished: actions.finished))
        }
    }
}
extension Gesture {
    public func sequenced<Other: Gesture>(before other: Other) -> SequenceGesture<Self, Other> { SequenceGesture(self, other) }
    public func simultaneously<Other: Gesture>(with other: Other) -> SimultaneousGesture<Self, Other> { SimultaneousGesture(self, other) }
    public func exclusively<Other: Gesture>(before other: Other) -> ExclusiveGesture<Self, Other> { ExclusiveGesture(self, other) }
}
/// A gesture that gives other values than the one it is made from.
public struct _MapGesture<Base: Gesture, Value>: Gesture {
    public typealias Body = Never
    let base: Base, transform: (Base.Value) -> Value
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        base._install(target, .init(changed: { actions.changed(transform($0)) }, ended: { actions.ended(transform($0)) }, finished: actions.finished))
    }
}
/// A gesture whose type is hidden.
public struct AnyGesture<Value>: Gesture {
    public typealias Body = Never
    private let install: (_GestureTarget, _GestureActions<Value>) -> Void
    public init<G: Gesture>(_ gesture: G) where G.Value == Value { install = { gesture._install($0, $1) } }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) { install(target, actions) }
}
extension Gesture {
    public func map<New>(_ transform: @escaping (Value) -> New) -> _MapGesture<Self, New> { _MapGesture(base: self, transform: transform) }
}
public struct GestureMask: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let none: Self = [], gesture = Self(rawValue: 1), subviews = Self(rawValue: 2), all: Self = [.gesture, .subviews]
}
extension View {
    /// Gestures on views inside win over those outside.
    nonisolated public func gesture<G: Gesture>(_ gesture: G, isEnabled: Bool = true) -> some View { GestureView(content: self, box: .init(gesture: gesture), isEnabled: isEnabled) { _ in } }
    nonisolated public func gesture<G: Gesture>(_ gesture: G, including mask: GestureMask) -> some View { GestureView(content: self, box: .init(gesture: gesture), isEnabled: mask.contains(.gesture), mutesInside: !mask.contains(.subviews)) { _ in } }
    nonisolated public func simultaneousGesture<G: Gesture>(_ gesture: G, including mask: GestureMask) -> some View { GestureView(content: self, box: .init(gesture: gesture), isEnabled: mask.contains(.gesture), mutesInside: !mask.contains(.subviews)) { $0.isSimultaneous = true } }
    nonisolated public func highPriorityGesture<G: Gesture>(_ gesture: G, including mask: GestureMask) -> some View { GestureView(content: self, box: .init(gesture: gesture), isEnabled: mask.contains(.gesture), mutesInside: !mask.contains(.subviews)) { $0.isHighPriority = true } }
    nonisolated public func simultaneousGesture<G: Gesture>(_ gesture: G, isEnabled: Bool = true) -> some View { GestureView(content: self, box: .init(gesture: gesture), isEnabled: isEnabled) { $0.isSimultaneous = true } }
    nonisolated public func highPriorityGesture<G: Gesture>(_ gesture: G, isEnabled: Bool = true) -> some View { GestureView(content: self, box: .init(gesture: gesture), isEnabled: isEnabled) { $0.isHighPriority = true } }
}

// MARK: Gesture recognizers of UIKit

/// Keeps the state that a gesture's description has.
@_spi(Host) public struct GestureHolder<G>: DynamicPropertyBox {
    public var gesture: G
    nonisolated public init(_ gesture: G) { self.gesture = gesture }
}
extension View {
    /// Marks the view as the place of a gesture recognizer, which `token` stands for.
    @_spi(Host) public func _recognizer(_ token: AnyObject, isEnabled: Bool) -> some View { interactive { if isEnabled, $0.isEnabled { $0.recognizer = token } } }
}
extension ViewHost {
    /// The gesture recognizers whose views are under a finger, inner ones first, with the frames of these views, and whether a view further
    /// inside, such as a button, takes taps.
    @_spi(Host) public func recognizers(at point: CGPoint) -> [(token: AnyObject, frame: CGRect, hasTapInside: Bool)] {
        var hasTapInside = false
        return (update().hitTest(point) ?? []).compactMap { hit in
            let inside = hasTapInside
            if hit.interaction.isEnabled, hit.interaction.onTap != nil { hasTapInside = true }
            return hit.interaction.recognizer.flatMap { token in place(ofRecognizer: token).map { (token, $0, inside) } }
        }
    }
    /// Whether something under a finger takes taps.
    @_spi(Host) public func takesTap(at point: CGPoint) -> Bool { (update().hitTest(point) ?? []).contains { $0.interaction.isEnabled && $0.interaction.onTap != nil } }
    /// Where the view of a gesture recognizer is now, in the window.
    @_spi(Host) public func place(ofRecognizer token: AnyObject) -> CGRect? {
        place(where: { $0.interaction?.recognizer === token }).map { CGRect(origin: $0.origin, size: $0.node.frame.size) }
    }
    /// Turns a point in the window into one in a coordinate space around the view of a gesture recognizer.
    @_spi(Host) public func convert(_ point: CGPoint, to space: CoordinateSpace, ofRecognizer token: AnyObject) -> CGPoint {
        guard let found = place(where: { $0.interaction?.recognizer === token }), let interaction = found.node.interaction else { return point }
        return point - interaction.start(of: space, found.origin)
    }
}

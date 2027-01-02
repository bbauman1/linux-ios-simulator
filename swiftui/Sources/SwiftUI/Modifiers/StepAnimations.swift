import Foundation

extension CGFloat: Animatable { nonisolated public var animatableData: CGFloat { get { self } set { self = newValue } } }
extension Double: Animatable { nonisolated public var animatableData: Double { get { self } set { self = newValue } } }
extension Float: Animatable { nonisolated public var animatableData: Float { get { self } set { self = newValue } } }
extension CGPoint: Animatable { nonisolated public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { .init(x, y) } set { (x, y) = (newValue.first, newValue.second) } } }
extension CGSize: Animatable { nonisolated public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { .init(width, height) } set { (width, height) = (newValue.first, newValue.second) } } }
extension CGRect: Animatable {
    nonisolated public var animatableData: AnimatablePair<CGPoint.AnimatableData, CGSize.AnimatableData> {
        get { .init(origin.animatableData, size.animatableData) }
        set { origin.animatableData = newValue.first; size.animatableData = newValue.second }
    }
}
extension Angle: Animatable { nonisolated public var animatableData: Double { get { radians } set { self = .radians(newValue) } } }
extension UnitPoint: Animatable { nonisolated public var animatableData: AnimatablePair<CGFloat, CGFloat> { get { .init(x, y) } set { self = UnitPoint(x: newValue.first, y: newValue.second) } } }

// MARK: - Phases

/// Shows its content in one phase after another, each reached with an animation. Without a trigger it goes round forever.
public struct PhaseAnimator<Phase: Equatable, Content: View>: View {
    private let phases: [Phase], trigger: AnyEquatable?, content: (Phase) -> Content, animation: (Phase) -> Animation?
    @State private var index = 0
    @State private var round = 0

    public init(_ phases: some Sequence<Phase>, trigger: some Equatable, @ViewBuilder content: @escaping (Phase) -> Content, animation: @escaping (Phase) -> Animation? = { _ in .default }) {
        (self.phases, self.trigger, self.content, self.animation) = (Array(phases), AnyEquatable(trigger), content, animation)
    }
    public init(_ phases: some Sequence<Phase>, @ViewBuilder content: @escaping (Phase) -> Content, animation: @escaping (Phase) -> Animation? = { _ in .default }) {
        (self.phases, trigger, self.content, self.animation) = (Array(phases), nil, content, animation)
    }
    public var body: some View {
        if !phases.isEmpty {
            content(phases[min(index, phases.count - 1)])
                .onChange(of: trigger) { round += 1 }
                .task(id: round) { @MainActor in
                    guard phases.count > 1, trigger == nil || round > 0, !Task.isCancelled else { return }
                    if trigger != nil { index = 0 }
                    repeat {
                        for next in 1...phases.count {
                            let next = next % phases.count, animation = animation(phases[next])
                            var transaction = Transaction(animation: animation)
                            transaction.isEndless = trigger == nil
                            withTransaction(transaction) { index = next }
                            // A step without an animation still shows for a frame.
                            let wait = min(max(animation?.duration ?? 0, 1 / 60), 1e6)
                            do { try await Task.sleep(nanoseconds: UInt64(wait * 1e9)) } catch { return }
                        }
                    } while trigger == nil
                }
        }
    }
}
struct AnyEquatable: Equatable {
    let value: Any, isEqual: (Any) -> Bool
    init<T: Equatable>(_ value: T) { (self.value, isEqual) = (value, { $0 as? T == value }) }
    static func == (a: Self, b: Self) -> Bool { a.isEqual(b.value) }
}
extension View {
    nonisolated public func phaseAnimator<Phase: Equatable>(_ phases: some Sequence<Phase>, trigger: some Equatable, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> some View, animation: @escaping (Phase) -> Animation? = { _ in .default }) -> some View {
        PhaseAnimator(phases, trigger: trigger, content: { content(PlaceholderContentView(view: AnyView(self)), $0) }, animation: animation)
    }
    nonisolated public func phaseAnimator<Phase: Equatable>(_ phases: some Sequence<Phase>, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> some View, animation: @escaping (Phase) -> Animation? = { _ in .default }) -> some View {
        PhaseAnimator(phases, content: { content(PlaceholderContentView(view: AnyView(self)), $0) }, animation: animation)
    }
}

// MARK: - Keyframes

/// One stretch of a track, from wherever the one before it ended.
public struct _KeyframeSegment<Data: VectorArithmetic> {
    enum Kind { case move, linear(UnitCurve), cubic(start: Data?, end: Data?), spring(Spring, start: Data?) }
    let to: Data, duration: Double, kind: Kind
    var isCubic: Bool { if case .cubic = kind { return true }; return false }
}
/// The steps of one property. An app's own type gives them in its body.
public protocol KeyframeTrackContent<Value> {
    associatedtype Value: Animatable = Body.Value
    associatedtype Body: KeyframeTrackContent where Body.Value == Value
    @KeyframeTrackContentBuilder<Value> var body: Body { get }
    var _segments: [_KeyframeSegment<Value.AnimatableData>] { get }
}
extension KeyframeTrackContent {
    public var _segments: [_KeyframeSegment<Value.AnimatableData>] { body._segments }
}
extension KeyframeTrackContent where Body == Self { public var body: Self { self } }
public struct LinearKeyframe<Value: Animatable>: KeyframeTrackContent {
    public typealias Body = Self
    public let _segments: [_KeyframeSegment<Value.AnimatableData>]
    public init(_ to: Value, duration: TimeInterval, timingCurve: UnitCurve = .linear) { _segments = [.init(to: to.animatableData, duration: duration, kind: .linear(timingCurve))] }
}
/// Passes smoothly through its value, unless its neighbours are of another kind.
public struct CubicKeyframe<Value: Animatable>: KeyframeTrackContent {
    public typealias Body = Self
    public let _segments: [_KeyframeSegment<Value.AnimatableData>]
    public init(_ to: Value, duration: TimeInterval, startVelocity: Value? = nil, endVelocity: Value? = nil) {
        _segments = [.init(to: to.animatableData, duration: duration, kind: .cubic(start: startVelocity?.animatableData, end: endVelocity?.animatableData))]
    }
}
public struct SpringKeyframe<Value: Animatable>: KeyframeTrackContent {
    public typealias Body = Self
    public let _segments: [_KeyframeSegment<Value.AnimatableData>]
    public init(_ to: Value, duration: TimeInterval? = nil, spring: Spring = Spring(), startVelocity: Value? = nil) {
        _segments = [.init(to: to.animatableData, duration: duration ?? spring.settlingDuration, kind: .spring(spring, start: startVelocity?.animatableData))]
    }
}
/// Jumps to its value.
public struct MoveKeyframe<Value: Animatable>: KeyframeTrackContent {
    public typealias Body = Self
    public let _segments: [_KeyframeSegment<Value.AnimatableData>]
    public init(_ to: Value) { _segments = [.init(to: to.animatableData, duration: 0, kind: .move)] }
}
public struct _KeyframeSegments<Value: Animatable>: KeyframeTrackContent { public typealias Body = Self; public let _segments: [_KeyframeSegment<Value.AnimatableData>] }
@resultBuilder public enum KeyframeTrackContentBuilder<Value: Animatable> {
    public static func buildExpression<K: KeyframeTrackContent>(_ content: K) -> _KeyframeSegments<Value> where K.Value == Value { .init(_segments: content._segments) }
    public static func buildBlock() -> _KeyframeSegments<Value> { .init(_segments: []) }
    public static func buildPartialBlock(first: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { first }
    public static func buildPartialBlock(accumulated: _KeyframeSegments<Value>, next: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { .init(_segments: accumulated._segments + next._segments) }
    public static func buildArray(_ parts: [_KeyframeSegments<Value>]) -> _KeyframeSegments<Value> { .init(_segments: parts.flatMap(\._segments)) }
    public static func buildOptional(_ part: _KeyframeSegments<Value>?) -> _KeyframeSegments<Value> { part ?? .init(_segments: []) }
    public static func buildEither(first part: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { part }
    public static func buildEither(second part: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { part }
}

/// Moves one property of a value.
public struct _KeyframeMotion<Root> {
    let duration: Double, apply: (inout Root, Double) -> Void
    init<Value: Animatable>(_ path: WritableKeyPath<Root, Value>, _ segments: [_KeyframeSegment<Value.AnimatableData>]) {
        duration = segments.reduce(0) { $0 + $1.duration }
        apply = { root, time in root[keyPath: path].animatableData = Self.value(segments, from: root[keyPath: path].animatableData, at: time) }
    }
    private static func value<Data: VectorArithmetic>(_ segments: [_KeyframeSegment<Data>], from start: Data, at time: Double) -> Data {
        func scaled(_ data: Data, _ factor: Double) -> Data { var data = data; data.scale(by: factor); return data }
        var from = start, speed = Data.zero, left = time
        for (index, segment) in segments.enumerated() {
            let way = segment.to - from, length = segment.duration
            guard length > 0 else { from = segment.to; speed = .zero; continue }
            let isHere = left < length, t = isHere ? max(left, 0) : length
            switch segment.kind {
            case .move: break
            case .linear(let curve):
                if isHere { return from + scaled(way, curve.value(at: t / length)) }
                speed = scaled(way, curve.velocity(at: 1) / length)
            case .cubic(let first, let last):
                let next = index + 1 < segments.count && segments[index + 1].isCubic ? segments[index + 1] : nil
                let a = first ?? speed, b = last ?? next.map { scaled($0.to - from, 1 / max(length + $0.duration, 1e-9)) } ?? .zero, s = t / length
                if isHere { return from + scaled(way, s * s * (3 - 2 * s)) + scaled(a, length * s * (1 - s) * (1 - s)) - scaled(b, length * s * s * (1 - s)) }
                speed = b
            case .spring(let spring, let first):
                if isHere { return from + spring.value(target: way, initialVelocity: first ?? speed, time: t) }
                speed = spring.velocity(target: way, initialVelocity: first ?? speed, time: length)
            }
            from = segment.to
            left -= length
        }
        return from
    }
}
public protocol Keyframes<Value> {
    associatedtype Value = Body.Value
    associatedtype Body: Keyframes where Body.Value == Value
    @KeyframesBuilder<Value> var body: Body { get }
    var _motions: [_KeyframeMotion<Value>] { get }
}
extension Keyframes { public var _motions: [_KeyframeMotion<Value>] { body._motions } }
extension Keyframes where Body == Self { public var body: Self { self } }
public struct KeyframeTrack<Root, Value: Animatable, Content: KeyframeTrackContent>: Keyframes where Content.Value == Value {
    public typealias Body = Self
    public let _motions: [_KeyframeMotion<Root>]
    public init(_ keyPath: WritableKeyPath<Root, Value>, @KeyframeTrackContentBuilder<Value> content: () -> Content) { _motions = [_KeyframeMotion(keyPath, content()._segments)] }
}
extension KeyframeTrack where Root == Value {
    public init(@KeyframeTrackContentBuilder<Value> content: () -> Content) { self.init(\.self, content: content) }
}
public struct _KeyframeGroup<Value>: Keyframes { public typealias Body = Self; public let _motions: [_KeyframeMotion<Value>] }
@resultBuilder public enum KeyframesBuilder<Value> {
    public static func buildExpression<K: Keyframes>(_ content: K) -> _KeyframeGroup<Value> where K.Value == Value { .init(_motions: content._motions) }
    public static func buildBlock() -> _KeyframeGroup<Value> { .init(_motions: []) }
    public static func buildPartialBlock(first: _KeyframeGroup<Value>) -> _KeyframeGroup<Value> { first }
    public static func buildPartialBlock(accumulated: _KeyframeGroup<Value>, next: _KeyframeGroup<Value>) -> _KeyframeGroup<Value> { .init(_motions: accumulated._motions + next._motions) }
    public static func buildFinalResult(_ part: _KeyframeGroup<Value>) -> _KeyframeGroup<Value> { part }
    public static func buildArray(_ parts: [_KeyframeGroup<Value>]) -> _KeyframeGroup<Value> { .init(_motions: parts.flatMap(\._motions)) }
    public static func buildOptional(_ part: _KeyframeGroup<Value>?) -> _KeyframeGroup<Value> { part ?? .init(_motions: []) }
    public static func buildEither(first part: _KeyframeGroup<Value>) -> _KeyframeGroup<Value> { part }
    public static func buildEither(second part: _KeyframeGroup<Value>) -> _KeyframeGroup<Value> { part }
}
extension KeyframesBuilder where Value: Animatable {
    /// Keyframes without a track move the value itself.
    public static func buildExpression<K: KeyframeTrackContent>(_ content: K) -> _KeyframeSegments<Value> where K.Value == Value { .init(_segments: content._segments) }
    public static func buildPartialBlock(first: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { first }
    public static func buildPartialBlock(accumulated: _KeyframeSegments<Value>, next: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { .init(_segments: accumulated._segments + next._segments) }
    public static func buildArray(_ parts: [_KeyframeSegments<Value>]) -> _KeyframeSegments<Value> { .init(_segments: parts.flatMap(\._segments)) }
    public static func buildOptional(_ part: _KeyframeSegments<Value>?) -> _KeyframeSegments<Value> { part ?? .init(_segments: []) }
    public static func buildEither(first part: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { part }
    public static func buildEither(second part: _KeyframeSegments<Value>) -> _KeyframeSegments<Value> { part }
    public static func buildFinalResult(_ part: _KeyframeSegments<Value>) -> _KeyframeGroup<Value> { .init(_motions: [_KeyframeMotion(\.self, part._segments)]) }
}

public struct KeyframeTimeline<Value> {
    private let start: Value, motions: [_KeyframeMotion<Value>]
    public init(initialValue: Value, @KeyframesBuilder<Value> content: () -> some Keyframes<Value>) { (start, motions) = (initialValue, content()._motions) }
    public var duration: TimeInterval { motions.map(\.duration).max() ?? 0 }
    public func value(time: Double) -> Value { var value = start; for motion in motions { motion.apply(&value, time) }; return value }
    public func value(progress: Double) -> Value { value(time: progress * duration) }
}
private struct KeyframePlayer<Value, Content: View>: View, Animatable {
    let timeline: KeyframeTimeline<Value>, start: Value, content: (Value) -> Content
    /// Grows by one with each time that the keyframes play.
    nonisolated var animatableData: Double
    var body: some View {
        let turn = animatableData - animatableData.rounded(.up) + 1
        content(animatableData <= 0 ? start : timeline.value(progress: turn))
    }
}
/// Moves a value along keyframes, for as long as it is on screen or each time that the trigger changes.
public struct KeyframeAnimator<Value, Path: Keyframes, Content: View>: View where Path.Value == Value {
    private let start: Value, trigger: AnyEquatable?, isRepeating: Bool, content: (Value) -> Content, keyframes: (Value) -> Path
    @State private var plays = 0.0
    public init(initialValue: Value, repeating: Bool = true, @ViewBuilder content: @escaping (Value) -> Content, @KeyframesBuilder<Value> keyframes: @escaping (Value) -> Path) {
        (start, trigger, isRepeating, self.content, self.keyframes) = (initialValue, nil, repeating, content, keyframes)
    }
    public init(initialValue: Value, trigger: some Equatable, @ViewBuilder content: @escaping (Value) -> Content, @KeyframesBuilder<Value> keyframes: @escaping (Value) -> Path) {
        (start, self.trigger, isRepeating, self.content, self.keyframes) = (initialValue, AnyEquatable(trigger), false, content, keyframes)
    }
    public var body: some View {
        let timeline = KeyframeTimeline(initialValue: start) { keyframes(start) }, once = Animation.linear(duration: timeline.duration)
        KeyframePlayer(timeline: timeline, start: start, content: content, animatableData: plays)
            .animation(isRepeating ? once.repeatForever(autoreverses: false) : once, value: plays)
            .onChange(of: trigger) { plays += 1 }
            .onAppear { if trigger == nil { plays = 1 } }
    }
}
extension View {
    nonisolated public func keyframeAnimator<Value>(initialValue: Value, repeating: Bool = true, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Value) -> some View, @KeyframesBuilder<Value> keyframes: @escaping (Value) -> some Keyframes<Value>) -> some View {
        KeyframeAnimator(initialValue: initialValue, repeating: repeating, content: { content(PlaceholderContentView(view: AnyView(self)), $0) }, keyframes: keyframes)
    }
    nonisolated public func keyframeAnimator<Value>(initialValue: Value, trigger: some Equatable, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Value) -> some View, @KeyframesBuilder<Value> keyframes: @escaping (Value) -> some Keyframes<Value>) -> some View {
        KeyframeAnimator(initialValue: initialValue, trigger: trigger, content: { content(PlaceholderContentView(view: AnyView(self)), $0) }, keyframes: keyframes)
    }
}

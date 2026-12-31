import Foundation

// Gestures with two fingers. The host reports a pinch as one movement, with its size and turn since it began.

struct PinchPoint { var center: CGPoint, scale: CGFloat, turn: Angle, scaleSpeed: CGFloat, turnSpeed: Angle, time: Date, moved = CGSize.zero }
struct PinchHandler {
    /// Whether the pinch has gone far enough for the gesture to begin.
    var begins: (PinchPoint) -> Bool
    var changed: (PinchPoint, CGRect) -> Void, ended: (PinchPoint, CGRect) -> Void, cancelled: () -> Void
}
private func unit(_ point: CGPoint, _ frame: CGRect) -> UnitPoint {
    UnitPoint(x: frame.width > 0 ? (point.x - frame.minX) / frame.width : 0.5, y: frame.height > 0 ? (point.y - frame.minY) / frame.height : 0.5)
}
public struct MagnifyGesture: Gesture {
    public typealias Body = Never
    public struct Value: Equatable, Sendable {
        public var time: Date, magnification: CGFloat, velocity: CGFloat, startAnchor: UnitPoint, startLocation: CGPoint
    }
    public var minimumScaleDelta: CGFloat
    nonisolated public init(minimumScaleDelta: CGFloat = 0.01) { self.minimumScaleDelta = minimumScaleDelta }
    var hearsFingers = true
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        guard hearsFingers else { return }
        func value(_ p: PinchPoint, _ frame: CGRect) -> Value {
            Value(time: p.time, magnification: p.scale, velocity: p.scaleSpeed, startAnchor: unit(p.center, frame), startLocation: p.center - frame.origin)
        }
        target.interaction.pinches.append(PinchHandler(begins: { [minimumScaleDelta] in abs($0.scale - 1) >= minimumScaleDelta }, changed: { actions.changed(value($0, $1)) },
                                                       ended: { actions.ended(value($0, $1)); actions.finished() }, cancelled: actions.finished))
    }
}
public struct RotateGesture: Gesture {
    public typealias Body = Never
    public struct Value: Equatable, Sendable {
        public var time: Date, rotation: Angle, velocity: Angle, startAnchor: UnitPoint, startLocation: CGPoint
    }
    public var minimumAngleDelta: Angle
    nonisolated public init(minimumAngleDelta: Angle = .degrees(1)) { self.minimumAngleDelta = minimumAngleDelta }
    var hearsFingers = true
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        guard hearsFingers else { return }
        func value(_ p: PinchPoint, _ frame: CGRect) -> Value {
            Value(time: p.time, rotation: p.turn, velocity: p.turnSpeed, startAnchor: unit(p.center, frame), startLocation: p.center - frame.origin)
        }
        target.interaction.pinches.append(PinchHandler(begins: { [minimumAngleDelta] in abs($0.turn.degrees) >= minimumAngleDelta.degrees }, changed: { actions.changed(value($0, $1)) },
                                                       ended: { actions.ended(value($0, $1)); actions.finished() }, cancelled: actions.finished))
    }
}
/// The older forms, whose values are only the size or the angle.
public struct MagnificationGesture: Gesture {
    public typealias Body = Never
    public typealias Value = CGFloat
    public var minimumScaleDelta: CGFloat
    nonisolated public init(minimumScaleDelta: CGFloat = 0.01) { self.minimumScaleDelta = minimumScaleDelta }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<CGFloat>) { MagnifyGesture(minimumScaleDelta: minimumScaleDelta).map(\.magnification)._install(target, actions) }
}
public struct RotationGesture: Gesture {
    public typealias Body = Never
    public typealias Value = Angle
    public var minimumAngleDelta: Angle
    nonisolated public init(minimumAngleDelta: Angle = .degrees(1)) { self.minimumAngleDelta = minimumAngleDelta }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Angle>) { RotateGesture(minimumAngleDelta: minimumAngleDelta).map(\.rotation)._install(target, actions) }
}

/// Everything two fingers do, from when both are down. Maps use it to tell pinching, turning and tilting apart.
@_spi(Builders) public struct _TwoFingerGesture: Gesture {
    public struct Value: Equatable, Sendable { public var start: CGPoint, moved: CGSize, scale: CGFloat, rotation: Angle }
    nonisolated public init() {}
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        func value(_ p: PinchPoint, _ frame: CGRect) -> Value { Value(start: p.center - frame.origin, moved: p.moved, scale: p.scale, rotation: p.turn) }
        target.interaction.pinches.append(PinchHandler(begins: { _ in true }, changed: { actions.changed(value($0, $1)) }, ended: { actions.ended(value($0, $1)); actions.finished() }, cancelled: actions.finished))
    }
}

/// A pinch while it lasts.
@MainActor final class PinchTracker {
    let handlers: [(handler: PinchHandler, frame: CGRect)]
    var begun: Set<Int> = [], point: PinchPoint, time: Double
    init(_ handlers: [(handler: PinchHandler, frame: CGRect)], _ point: PinchPoint, _ time: Double) { (self.handlers, self.point, self.time) = (handlers, point, time) }
}
extension ViewHost {
    /// Two fingers come down around a point. What one finger was doing ends.
    public func pinchBegan(at center: CGPoint, time: Double) {
        touchCancelled()
        guard pinch == nil else { return }
        var found: [(handler: PinchHandler, frame: CGRect)] = [], hasMain = false
        for (interaction, _) in interactions(at: center) where interaction.isEnabled && !interaction.pinches.isEmpty {
            // The innermost one, and all that work next to others.
            guard interaction.isSimultaneous || !hasMain, let place = place(where: { $0.interaction === interaction }) else { continue }
            if !interaction.isSimultaneous { hasMain = true }
            found += interaction.pinches.map { ($0, CGRect(origin: place.origin, size: place.node.frame.size)) }
        }
        pinch = PinchTracker(found, PinchPoint(center: center, scale: 1, turn: .zero, scaleSpeed: 0, turnSpeed: .zero, time: Date()), time)
    }
    /// How far the fingers are apart, as a factor of the distance at the start, how far they have turned, and how far the middle between them has moved.
    public func pinchChanged(scale: Double, rotation: Angle = .zero, moved: CGSize = .zero, time: Double) {
        guard let pinch else { return }
        advance(to: time)
        let step = max(time - pinch.time, 0.001), last = pinch.point
        pinch.point = PinchPoint(center: last.center, scale: scale, turn: rotation, scaleSpeed: (scale - last.scale) / step, turnSpeed: .radians((rotation.radians - last.turn.radians) / step), time: Date(), moved: moved)
        pinch.time = time
        for (index, entry) in pinch.handlers.enumerated() {
            if !pinch.begun.contains(index) { guard entry.handler.begins(pinch.point) else { continue }; pinch.begun.insert(index) }
            entry.handler.changed(pinch.point, entry.frame)
        }
        update()
    }
    public func pinchEnded(time: Double) {
        guard let pinch else { return }
        self.pinch = nil
        advance(to: time)
        for index in pinch.begun.sorted() { pinch.handlers[index].handler.ended(pinch.point, pinch.handlers[index].frame) }
        update()
    }
}

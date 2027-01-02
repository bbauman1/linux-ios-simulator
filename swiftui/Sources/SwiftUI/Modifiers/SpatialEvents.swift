import Foundation

/// The fingers and pointers on a view, for `SpatialEventGesture`. Here there is one finger at a time.
public struct SpatialEventCollection: Collection, Equatable, Sendable {
    public struct Event: Identifiable, Equatable, Sendable {
        public struct ID: Hashable, Sendable { let number: Int }
        public enum Kind: Hashable, Sendable { case touch, directPinch, indirectPinch, pointer, pencil }
        public enum Phase: Hashable, Sendable { case active, ended, cancelled }
        public var id: ID, timestamp: TimeInterval, kind: Kind, location: CGPoint, phase: Phase
        /// How a pencil is held.
        public struct InputDevicePose: Hashable, Sendable { public var altitude: Angle, azimuth: Angle }
        public var inputDevicePose: InputDevicePose?, modifierKeys: EventModifiers = []
    }
    public struct Index: Comparable, Hashable, Sendable {
        let place: Int
        public static func < (a: Self, b: Self) -> Bool { a.place < b.place }
    }
    private var events: [Event]
    public struct Iterator: IteratorProtocol {
        var rest: ArraySlice<Event>
        public mutating func next() -> Event? { rest.popFirst() }
    }
    public func makeIterator() -> Iterator { Iterator(rest: events[...]) }
    init(_ events: [Event]) { self.events = events }
    public init() { events = [] }
    public var startIndex: Index { Index(place: 0) }
    public var endIndex: Index { Index(place: events.count) }
    public func index(after i: Index) -> Index { Index(place: i.place + 1) }
    public subscript(position: Index) -> Event { events[position.place] }
    public subscript(id: Event.ID) -> Event? {
        get { events.first { $0.id == id } }
        set {
            let place = events.firstIndex { $0.id == id }
            switch (place, newValue) {
            case (let place?, let event?): events[place] = event
            case (let place?, nil): events.remove(at: place)
            case (nil, let event?): events.append(event)
            case (nil, nil): break
            }
        }
    }
}
/// Reports each touch from the moment it lands.
public struct SpatialEventGesture: Gesture {
    public typealias Body = Never
    public typealias Value = SpatialEventCollection
    public let coordinateSpace: CoordinateSpace
    nonisolated public init(coordinateSpace: CoordinateSpace = .local) { self.coordinateSpace = coordinateSpace }
    nonisolated public init(coordinateSpace: some CoordinateSpaceProtocol) { self.init(coordinateSpace: coordinateSpace.coordinateSpace) }
    private static var count = 0
    private final class Progress { var id: Int?, last: SpatialEventCollection.Event? }
    public func _install(_ target: _GestureTarget, _ actions: _GestureActions<Value>) {
        let progress = Progress()
        func event(_ drag: DragGesture.Value, _ phase: SpatialEventCollection.Event.Phase) -> Value {
            if progress.id == nil { Self.count += 1; progress.id = Self.count }
            let event = SpatialEventCollection.Event(id: .init(number: progress.id!), timestamp: drag.time.timeIntervalSinceReferenceDate, kind: .touch, location: drag.location, phase: phase)
            progress.last = event
            return Value([event])
        }
        DragGesture(minimumDistance: 0, coordinateSpace: coordinateSpace)._install(target, .init(changed: { actions.changed(event($0, .active)) },
            ended: { actions.ended(event($0, .ended)); progress.last = nil }, finished: {
                // A touch that the system took away ends too.
                if var last = progress.last { last.phase = .cancelled; actions.ended(Value([last])) }
                (progress.id, progress.last) = (nil, nil)
                actions.finished()
            }))
    }
}

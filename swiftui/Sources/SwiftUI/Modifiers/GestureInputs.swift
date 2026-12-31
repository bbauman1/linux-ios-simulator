import Foundation

/// What a gesture listens to. All touches here are those of a finger: the viewer's mouse stands for one.
public struct GestureInputKinds: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let directTouch = Self(rawValue: 1), indirectTouch = Self(rawValue: 2), pencil = Self(rawValue: 4), pointer = Self(rawValue: 8)
    public static let all = Self(rawValue: ~0)
    var hasFingers: Bool { contains(.directTouch) }
}
extension TapGesture {
    nonisolated public init(count: Int = 1, inputKinds: GestureInputKinds) { self.init(count: count); hearsFingers = inputKinds.hasFingers }
}
extension SpatialTapGesture {
    nonisolated public init(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local, inputKinds: GestureInputKinds) { self.init(count: count, coordinateSpace: coordinateSpace); hearsFingers = inputKinds.hasFingers }
}
extension LongPressGesture {
    nonisolated public init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, inputKinds: GestureInputKinds) { self.init(minimumDuration: minimumDuration, maximumDistance: maximumDistance); hearsFingers = inputKinds.hasFingers }
}
extension DragGesture {
    nonisolated public init(minimumDistance: CGFloat = 10, coordinateSpace: some CoordinateSpaceProtocol = .local, inputKinds: GestureInputKinds) { self.init(minimumDistance: minimumDistance, coordinateSpace: coordinateSpace); hearsFingers = inputKinds.hasFingers }
}
extension MagnifyGesture {
    nonisolated public init(minimumScaleDelta: CGFloat = 0.01, inputKinds: GestureInputKinds) { self.init(minimumScaleDelta: minimumScaleDelta); hearsFingers = inputKinds.hasFingers }
}
extension RotateGesture {
    nonisolated public init(minimumAngleDelta: Angle = .degrees(1), inputKinds: GestureInputKinds) { self.init(minimumAngleDelta: minimumAngleDelta); hearsFingers = inputKinds.hasFingers }
}
extension View {
    nonisolated public func onTapGesture(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local, inputKinds: GestureInputKinds, perform action: @escaping (CGPoint) -> Void) -> some View {
        gesture(SpatialTapGesture(count: count, coordinateSpace: coordinateSpace).onEnded { action($0.location) }, isEnabled: inputKinds.hasFingers)
    }
    @ViewBuilder nonisolated public func onLongPressGesture(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, inputKinds: GestureInputKinds, perform action: @escaping () -> Void, onPressingChanged: ((Bool) -> Void)? = nil) -> some View {
        if inputKinds.hasFingers { onLongPressGesture(minimumDuration: minimumDuration, maximumDistance: maximumDistance, perform: action, onPressingChanged: onPressingChanged) } else { self }
    }
    // The names are for recognizers of UIKit that wait for a gesture to fail, which ours can't.
    nonisolated public func gesture<G: Gesture>(_ gesture: G, name: String, isEnabled: Bool = true) -> some View { self.gesture(gesture, isEnabled: isEnabled) }
    nonisolated public func simultaneousGesture<G: Gesture>(_ gesture: G, name: String, isEnabled: Bool = true) -> some View { simultaneousGesture(gesture, isEnabled: isEnabled) }
    nonisolated public func highPriorityGesture<G: Gesture>(_ gesture: G, name: String, isEnabled: Bool = true) -> some View { highPriorityGesture(gesture, isEnabled: isEnabled) }
}

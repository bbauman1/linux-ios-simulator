import Foundation

/// The hinge of a folding iPhone. The devices here have none, so views only ever hear that there is no hinge.
public struct DeviceHinge: Hashable, Sendable {
    public struct Status: Hashable, Sendable {
        private let value: Int
        public static var closed: Status { .init(value: 0) }
        public static var partiallyOpen: Status { .init(value: 1) }
        public static var fullyOpen: Status { .init(value: 2) }
    }
    public let angle: Angle, status: Status
}
public struct DeviceHingeContext: Hashable, Sendable {
    public let hinge: DeviceHinge?
    @_spi(Host) public init(hinge: DeviceHinge?) { self.hinge = hinge }
}
private struct HingeChange: ViewModifier {
    let isEnabled: Bool, action: (DeviceHingeContext, DeviceHingeContext) -> Void
    @State private var told = false
    func body(content: Content) -> some View {
        content.onChange(of: isEnabled, initial: true) { _, on in
            guard on, !told else { return }
            told = true
            let none = DeviceHingeContext(hinge: nil)
            action(none, none)
        }
    }
}
extension View {
    /// Calls the action with the hinge as it is at first, which is none here.
    nonisolated public func onHingeChange(isEnabled: Bool = true, _ action: @escaping (DeviceHingeContext, DeviceHingeContext) -> Void) -> some View {
        modifier(HingeChange(isEnabled: isEnabled, action: action))
    }
}

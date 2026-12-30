/// The hinge of an iPhone that folds. No device here has one.
public struct DeviceHinge: Hashable, Sendable {
    public struct Status: Hashable, Sendable {
        private let name: String
        public static let closed = Status(name: "closed"), partiallyOpen = Status(name: "partiallyOpen"), fullyOpen = Status(name: "fullyOpen")
    }
    public var angle: Angle, status: Status
}
public struct DeviceHingeContext: Hashable, Sendable { public var hinge: DeviceHinge? }
extension View {
    /// Says once that there is no hinge.
    nonisolated public func onHingeChange(isEnabled: Bool = true, _ action: @escaping (DeviceHingeContext, DeviceHingeContext) -> Void) -> some View {
        onChange(of: isEnabled, initial: true) { _, isEnabled in if isEnabled { action(DeviceHingeContext(), DeviceHingeContext()) } }
    }
}

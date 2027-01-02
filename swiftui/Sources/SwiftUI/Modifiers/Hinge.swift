import Foundation

/// The hinge of a folding iPhone. On other devices views hear once that there is none.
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

/// A folding iPhone as the app finds it. The place of the fold comes from the pictures of a catalog app by others (iPhone-Duo-by-Examples)
/// and isn't measured yet. The angles at which the status changes are guesses.
@_spi(Host) public struct DeviceFold: Hashable, Sendable {
    /// In degrees: 0 is closed, 180 is flat.
    public var angle: Double
    /// The screen that is on: the one inside, or the one outside when it is closed.
    public var screen: CGSize
    public init(angle: Double, screen: CGSize) { (self.angle, self.screen) = (angle, screen) }
    public var isOpen: Bool { angle >= 10 }
    var isPartlyOpen: Bool { isOpen && angle < 170 }
    var hinge: DeviceHinge { DeviceHinge(angle: .degrees(angle), status: !isOpen ? .closed : isPartlyOpen ? .partiallyOpen : .fullyOpen) }
    /// Whether the bars are at the side. By Apple's guidelines that is so except on the inner display held upright.
    public var hasVerticalBar: Bool { !isOpen || screen.width > screen.height }
    /// 20 points on each side of the line where the inner display folds. The line halves the longer side.
    var division: CGRect? {
        guard isOpen else { return nil }
        return screen.width > screen.height ? CGRect(x: screen.width / 2 - 20, y: 0, width: 40, height: screen.height) : CGRect(x: 0, y: screen.height / 2 - 20, width: screen.width, height: 40)
    }
    /// What the clock and the signals take at the top of the vertical bar. The height is a guess.
    var statusArea: CGRect? { isOpen && hasVerticalBar ? CGRect(x: screen.width - 84, y: 0, width: 84, height: 112) : nil }
}
private struct DeviceFoldKey: EnvironmentKey { static var defaultValue: DeviceFold? { nil } }
extension EnvironmentValues {
    @_spi(Host) public var deviceFold: DeviceFold? { get { self[DeviceFoldKey.self] } set { self[DeviceFoldKey.self] = newValue } }
}

private struct HingeChange: ViewModifier {
    let isEnabled: Bool, action: (DeviceHingeContext, DeviceHingeContext) -> Void
    @Environment(\.deviceFold) private var fold
    /// What the action heard last.
    @State private var told: DeviceHingeContext?
    private struct Now: Equatable { let isEnabled: Bool, context: DeviceHingeContext }
    func body(content: Content) -> some View {
        content.onChange(of: Now(isEnabled: isEnabled, context: DeviceHingeContext(hinge: fold?.hinge)), initial: true) { _, now in
            guard now.isEnabled, told != now.context else { return }
            let old = told ?? now.context
            told = now.context
            action(old, now.context)
        }
    }
}
extension View {
    /// Calls the action with the hinge as it is at first, and whenever it moves.
    nonisolated public func onHingeChange(isEnabled: Bool = true, _ action: @escaping (DeviceHingeContext, DeviceHingeContext) -> Void) -> some View {
        modifier(HingeChange(isEnabled: isEnabled, action: action))
    }
}

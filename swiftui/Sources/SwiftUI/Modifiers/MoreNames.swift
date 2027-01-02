import Foundation

// MARK: - Hardware that an iPhone doesn't have, and settings that change nothing here

public enum PencilPreferredAction: Hashable, Sendable { case ignore, switchEraser, switchPrevious, showColorPalette, showInkAttributes, showContextualPalette, runSystemShortcut }
public struct PencilHoverPose: Hashable, Sendable { public let location: CGPoint, anchor: UnitPoint, zDistance: CGFloat, altitude: Angle, azimuth: Angle, roll: Angle }
public struct PencilDoubleTapGestureValue: Hashable, Sendable { public let hoverPose: PencilHoverPose? }
public struct PencilSqueezeGestureValue: Hashable, Sendable { public let hoverPose: PencilHoverPose? }
public enum PencilSqueezeGesturePhase: Hashable, Sendable { case active(PencilSqueezeGestureValue), ended(PencilSqueezeGestureValue), failed }
public struct TextInputDictationActivation: Hashable, Sendable { let name: String; public static let onLook = Self(name: "onLook"), onSelect = Self(name: "onSelect") }
public struct TextInputDictationBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), preventDictation = Self(name: "preventDictation")
    public static func inline(activation: TextInputDictationActivation) -> Self { Self(name: "inline") }
}
/// How the layers of a symbol are colored. Ours are always flat.
public struct SymbolColorRenderingMode: Hashable, Sendable { let name: String; public static let flat = Self(name: "flat"), gradient = Self(name: "gradient") }
/// How a symbol shows its variable value. Ours always changes the color of its layers.
public struct SymbolVariableValueMode: Hashable, Sendable { let name: String; public static let color = Self(name: "color"), draw = Self(name: "draw") }
public struct ButtonSizing: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), fitted = Self(name: "fitted"), flexible = Self(name: "flexible") }
extension View {
    /// There is no Apple Pencil.
    nonisolated public func onPencilDoubleTap(perform action: @escaping (PencilDoubleTapGestureValue) -> Void) -> some View { self }
    nonisolated public func onPencilSqueeze(perform action: @escaping (PencilSqueezeGesturePhase) -> Void) -> some View { self }
    nonisolated public func searchDictationBehavior(_ behavior: TextInputDictationBehavior) -> some View { self }
    nonisolated public func symbolColorRenderingMode(_ mode: SymbolColorRenderingMode?) -> some View { environment(\.symbolColorRenderingMode, mode) }
    nonisolated public func symbolVariableValueMode(_ mode: SymbolVariableValueMode?) -> some View { environment(\.symbolVariableValueMode, mode) }
    /// Whether a button takes all the width it gets.
    nonisolated public func buttonSizing(_ sizing: ButtonSizing) -> some View { transformEnvironment(\.buttonIsFlexible) { if sizing != .automatic { $0 = sizing == .flexible } }.environment(\.buttonSizing, sizing) }
    nonisolated public func toolbarForegroundStyle<S: ShapeStyle>(_ style: S, for bars: ToolbarPlacement...) -> some View { self }
    nonisolated public func navigationLinkIndicatorVisibility(_ visibility: Visibility) -> some View { environment(\.navigationLinkIndicatorVisibility, visibility) }
    /// In the labels inside, the room between icon and title.
    nonisolated public func labelIconToTitleSpacing(_ spacing: CGFloat) -> some View { environment(\.labelIconToTitleSpacing, spacing) }
    nonisolated public func labelReservedIconWidth(_ width: CGFloat) -> some View { environment(\.labelReservedIconWidth, width) }
}
extension Image {
    public func symbolColorRenderingMode(_ mode: SymbolColorRenderingMode?) -> Image { self }
    public func symbolVariableValueMode(_ mode: SymbolVariableValueMode?) -> Image { self }
}
private struct IndicatorKey: EnvironmentKey { static var defaultValue: Visibility { .automatic } }
private struct IconSpacingKey: EnvironmentKey { static var defaultValue: CGFloat? { nil } }
private struct IconWidthKey: EnvironmentKey { static var defaultValue: CGFloat? { nil } }
private struct FlexibleButtonKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    public var navigationLinkIndicatorVisibility: Visibility { get { self[IndicatorKey.self] } set { self[IndicatorKey.self] = newValue } }
    public var labelIconToTitleSpacing: CGFloat? { get { self[IconSpacingKey.self] } set { self[IconSpacingKey.self] = newValue } }
    public var labelReservedIconWidth: CGFloat? { get { self[IconWidthKey.self] } set { self[IconWidthKey.self] = newValue } }
    var buttonIsFlexible: Bool { get { self[FlexibleButtonKey.self] } set { self[FlexibleButtonKey.self] = newValue } }
    public var preferredPencilDoubleTapAction: PencilPreferredAction { .ignore }
    public var preferredPencilSqueezeAction: PencilPreferredAction { .ignore }
}

// MARK: - Scenes

/// Work the system starts while the app is in the background. Here it starts when somebody asks: `simview background_task <identifier>`.
public struct BackgroundTask<Request, Response>: Sendable {
    /// The identifier that the app submitted a request with. Nil for what never starts here, such as downloads that went on without the app.
    var identifier: String?
    var request: (@Sendable () -> Request)?
}
extension BackgroundTask where Request == Void, Response == Void {
    public static func appRefresh(_ identifier: String) -> Self { Self(identifier: identifier, request: {}) }
    public static func processingTask(_ identifier: String) -> Self { Self(identifier: identifier, request: {}) }
}
extension BackgroundTask where Request == String?, Response == Void { public static var appRefresh: Self { Self(identifier: "", request: { nil }) } }
extension BackgroundTask where Request == String, Response == Void {
    public static var urlSession: Self { Self() }
    public static func urlSession(matching: @escaping @Sendable (String) -> Bool) -> Self { Self() }
}
extension BackgroundTask where Request == Void, Response == Void { public static func urlSession(_ identifier: String) -> Self { Self() } }
/// The actions of the app's scenes, by the identifier of their task.
enum BackgroundTaskActions {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var actions: [String: @Sendable () async -> Void] = [:]
    static func set(_ identifier: String, _ action: @escaping @Sendable () async -> Void) { lock.withLock { actions[identifier] = action } }
    /// An action without an identifier takes what no other one does.
    static func action(for identifier: String) -> (@Sendable () async -> Void)? { lock.withLock { actions[identifier] ?? actions[""] } }
}
/// Starts a task as the system would. Returns whether a scene has an action for it. The screen looks it up by name.
@_cdecl("tapsim_background_task_scene") public func _startBackgroundTask(_ identifier: UnsafePointer<CChar>, _ done: @escaping @convention(c) (UnsafePointer<CChar>) -> Void) -> Bool {
    let name = String(cString: identifier)
    guard let action = BackgroundTaskActions.action(for: name) else { return false }
    Task { await action(); name.withCString { done($0) } }
    return true
}
public struct SceneLaunchBehavior: Sendable { public static let automatic = Self(), presented = Self(), suppressed = Self() }
public struct SceneRestorationBehavior: Sendable { public static let automatic = Self(), disabled = Self() }
extension Scene {
    public func backgroundTask<D, R>(_ task: BackgroundTask<D, R>, action: @escaping @Sendable (D) async -> R) -> some Scene {
        if let identifier = task.identifier, let request = task.request { BackgroundTaskActions.set(identifier) { _ = await action(request()) } }
        return self
    }
    public func defaultPosition(_ position: UnitPoint) -> some Scene { self }
    public func defaultLaunchBehavior(_ behavior: SceneLaunchBehavior) -> some Scene { self }
    public func restorationBehavior(_ behavior: SceneRestorationBehavior) -> some Scene { self }
}

// MARK: - Colors

extension Color.Resolved {
    private static func linear(_ v: Float) -> Float { v < 0 ? -linear(-v) : v <= 0.04045 ? v / 12.92 : powf((v + 0.055) / 1.055, 2.4) }
    private static func encoded(_ v: Float) -> Float { v < 0 ? -encoded(-v) : v <= 0.0031308 ? v * 12.92 : 1.055 * powf(v, 1 / 2.4) - 0.055 }
    public var linearRed: Float { get { Self.linear(red) } set { red = Self.encoded(newValue) } }
    public var linearGreen: Float { get { Self.linear(green) } set { green = Self.encoded(newValue) } }
    public var linearBlue: Float { get { Self.linear(blue) } set { blue = Self.encoded(newValue) } }
}

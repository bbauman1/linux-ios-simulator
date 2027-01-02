import Foundation

// Settings that an app can read, with the values they have on an iPhone where nothing was changed, and modifiers for
// things that an iPhone doesn't show.

public enum BackgroundProminence: Hashable, Sendable { case standard, increased }
public enum SidebarRowSize: Hashable, Sendable { case small, medium, large }
public struct TabBarPlacement: Hashable, Sendable {
    let name: String
    public static let bottomBar = Self(name: "bottomBar"), ornament = Self(name: "ornament"), pageIndicator = Self(name: "pageIndicator"), sidebar = Self(name: "sidebar"), topBar = Self(name: "topBar")
}
public struct ToolbarLabelStyle: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), titleAndIcon = Self(name: "titleAndIcon"), titleOnly = Self(name: "titleOnly"), iconOnly = Self(name: "iconOnly")
}
public struct FindContext {
    public let isPresented: Binding<Bool>, supportsReplace: Bool
    public init(isPresented: Binding<Bool>, supportsReplace: Bool) { (self.isPresented, self.supportsReplace) = (isPresented, supportsReplace) }
}
public struct DocumentConfiguration: Sendable { public let fileURL: URL?, isEditable: Bool }
public struct SearchSuggestionsPlacement: Equatable, Sendable {
    let set: Set
    public static let automatic = Self(set: []), content = Self(set: .content), menu = Self(set: .menu)
    public struct Set: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public typealias Element = Set
        public static let content = Set(rawValue: 1), menu = Set(rawValue: 2)
    }
}

private struct ScrollIndicatorKey<Axis>: EnvironmentKey { static var defaultValue: ScrollIndicatorVisibility { .automatic } }
private enum ForHorizontal {}
private enum ForVertical {}
private struct MenuIndicatorKey: EnvironmentKey { static var defaultValue: Visibility { .automatic } }
private struct ProminenceKey: EnvironmentKey { static var defaultValue: BackgroundProminence { .standard } }
private struct HeaderHeightKey: EnvironmentKey { static var defaultValue: CGFloat? { nil } }
private struct RowSizeKey: EnvironmentKey { static var defaultValue: SidebarRowSize { .medium } }
private struct FocusEffectKey: EnvironmentKey { static var defaultValue: Bool { true } }
private struct HoverEffectKey: EnvironmentKey { static var defaultValue: Bool { true } }
private struct DrawingGroupKey: EnvironmentKey { static var defaultValue: Bool { false } }

extension EnvironmentValues {
    public var horizontalScrollIndicatorVisibility: ScrollIndicatorVisibility { get { self[ScrollIndicatorKey<ForHorizontal>.self] } set { self[ScrollIndicatorKey<ForHorizontal>.self] = newValue } }
    public var verticalScrollIndicatorVisibility: ScrollIndicatorVisibility { get { self[ScrollIndicatorKey<ForVertical>.self] } set { self[ScrollIndicatorKey<ForVertical>.self] = newValue } }
    public var menuIndicatorVisibility: Visibility { get { self[MenuIndicatorKey.self] } set { self[MenuIndicatorKey.self] = newValue } }
    public var backgroundProminence: BackgroundProminence { get { self[ProminenceKey.self] } set { self[ProminenceKey.self] = newValue } }
    public var defaultMinListHeaderHeight: CGFloat? { get { self[HeaderHeightKey.self] } set { self[HeaderHeightKey.self] = newValue } }
    public var sidebarRowSize: SidebarRowSize { get { self[RowSizeKey.self] } set { self[RowSizeKey.self] = newValue } }
    public var isFocusEffectEnabled: Bool { get { self[FocusEffectKey.self] } set { self[FocusEffectKey.self] = newValue } }
    public var isHoverEffectEnabled: Bool { get { self[HoverEffectKey.self] } set { self[HoverEffectKey.self] = newValue } }
    public var contentTransitionAddsDrawingGroup: Bool { get { self[DrawingGroupKey.self] } set { self[DrawingGroupKey.self] = newValue } }

    public var accessibilityAssistiveAccessEnabled: Bool { false }
    public var accessibilityDimFlashingLights: Bool { false }
    public var accessibilityLargeContentViewerEnabled: Bool { false }
    public var accessibilityPlayAnimatedImages: Bool { true }
    public var accessibilityPrefersCrossFadeTransitions: Bool { false }
    public var accessibilityQuickActionsEnabled: Bool { false }
    public var accessibilityReduceHighlightingEffects: Bool { false }
    public var accessibilityShowBorders: Bool { false }
    public var isActivityUpdateReduced: Bool { false }
    public var isTabViewSidebarAvailable: Bool { false }
    public var isUserAuthenticationEnabled: Bool { true }
    public var supportsImagePlayground: Bool { false }
    public var supportsRemoteScenes: Bool { false }
    public var systemPrefersReducedResourceUsage: Bool { false }
    public var searchSuggestionsPlacement: SearchSuggestionsPlacement { .content }
    public var tabBarPlacement: TabBarPlacement? { .bottomBar }
    public var toolbarLabelStyle: ToolbarLabelStyle? { nil }
    public var findContext: FindContext? { nil }
    public var documentConfiguration: DocumentConfiguration? { nil }
}

public struct ScrollGestureAxisLock: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), enabled = Self(name: "enabled"), disabled = Self(name: "disabled"), directional = Self(name: "directional")
}
private struct AxisLockKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var locksScrollAxis: Bool { get { self[AxisLockKey.self] } set { self[AxisLockKey.self] = newValue } } }
extension View {
    /// Counts for scroll views that move in both directions. By itself, ours doesn't lock them.
    nonisolated public func scrollGestureAxisLock(_ lock: ScrollGestureAxisLock) -> some View { environment(\.locksScrollAxis, lock == .enabled || lock == .directional) }
}
public enum LayoutDirectionBehavior: Hashable, Sendable {
    case fixed, mirrors(in: LayoutDirection)
    public static var mirrors: Self { .mirrors(in: .rightToLeft) }
}
private struct LayoutDirectionModifier: ViewModifier {
    let behavior: LayoutDirectionBehavior
    @Environment(\.layoutDirection) private var direction
    func body(content: Content) -> some View {
        var isMirrored = false
        if case .mirrors(let wanted) = behavior { isMirrored = wanted == direction }
        return content.scaleEffect(x: isMirrored ? -1 : 1, y: 1)
    }
}
extension View {
    /// Whether the view is turned around where text runs in the given direction.
    nonisolated public func layoutDirectionBehavior(_ behavior: LayoutDirectionBehavior) -> some View { modifier(LayoutDirectionModifier(behavior: behavior)) }
    nonisolated public func searchSuggestions(_ visibility: Visibility, for placements: SearchSuggestionsPlacement.Set) -> some View {
        // On an iPhone, suggestions only exist in the content.
        transformPreference(BarKey.self) { if visibility == .hidden, placements.contains(.content) { $0.suggestions = nil } }
    }

    // Without an effect on an iPhone, or for hardware and windows that ours doesn't have.
    nonisolated public func writingToolsAffordanceVisibility(_ visibility: Visibility) -> some View { self }
    nonisolated public func allowsWindowActivationEvents(_ value: Bool? = true) -> some View { self }
    nonisolated public func onInteractiveResizeChange(_ action: @escaping (Bool) -> Void) -> some View { self }
    nonisolated public func dialogSuppressionToggle(isSuppressed: Binding<Bool>) -> some View { self }
    nonisolated public func dialogSuppressionToggle(_ title: Text, isSuppressed: Binding<Bool>) -> some View { self }
    nonisolated public func dialogSuppressionToggle(_ title: LocalizedStringKey, isSuppressed: Binding<Bool>) -> some View { self }
    @_disfavoredOverload nonisolated public func dialogSuppressionToggle<S: StringProtocol>(_ title: S, isSuppressed: Binding<Bool>) -> some View { self }
    nonisolated public func fileDialogCustomizationID(_ id: String) -> some View { self }
    nonisolated public func fileDialogImportsUnresolvedAliases(_ imports: Bool) -> some View { self }
    nonisolated public func interactionActivityTrackingTag(_ tag: String) -> some View { self }
}

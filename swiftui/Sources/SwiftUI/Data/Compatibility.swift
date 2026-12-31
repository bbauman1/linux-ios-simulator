import Foundation

// Older names that many apps still use.

public enum ColorRenderingMode: Hashable, Sendable { case nonLinear, linear, extendedLinear }

public enum ContentSizeCategory: Hashable, CaseIterable, Sendable {
    case extraSmall, small, medium, large, extraLarge, extraExtraLarge, extraExtraExtraLarge
    case accessibilityMedium, accessibilityLarge, accessibilityExtraLarge, accessibilityExtraExtraLarge, accessibilityExtraExtraExtraLarge
    public var isAccessibilityCategory: Bool { size.isAccessibilitySize }
    var size: DynamicTypeSize { DynamicTypeSize.allCases[Self.allCases.firstIndex(of: self)!] }
    init(_ size: DynamicTypeSize) { self = Self.allCases[DynamicTypeSize.allCases.firstIndex(of: size)!] }
    public static func < (a: Self, b: Self) -> Bool { a.size < b.size }
    public static func <= (a: Self, b: Self) -> Bool { a.size <= b.size }
    public static func > (a: Self, b: Self) -> Bool { a.size > b.size }
    public static func >= (a: Self, b: Self) -> Bool { a.size >= b.size }
}
/// What the person chose in Settings > Accessibility. The app is told, but SwiftUI's own look stays the same.
public struct _AccessibilitySettings: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let reduceMotion = Self(rawValue: 1), reduceTransparency = Self(rawValue: 2), differentiateWithoutColor = Self(rawValue: 4), buttonShapes = Self(rawValue: 8)
    public static let voiceOver = Self(rawValue: 16), increaseContrast = Self(rawValue: 32), boldText = Self(rawValue: 64)
}
private struct AccessibilitySettingsKey: EnvironmentKey { static var defaultValue: _AccessibilitySettings { [] } }
private struct LegibilityWeightKey: EnvironmentKey { static var defaultValue: LegibilityWeight? { nil } }
private struct AccessibilityEnabledKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    public var sizeCategory: ContentSizeCategory { get { ContentSizeCategory(dynamicTypeSize) } set { dynamicTypeSize = newValue.size } }
    public var _accessibilitySettings: _AccessibilitySettings { get { self[AccessibilitySettingsKey.self] } set { self[AccessibilitySettingsKey.self] = newValue } }
    public var accessibilityEnabled: Bool { get { self[AccessibilityEnabledKey.self] } set { self[AccessibilityEnabledKey.self] = newValue } }
    /// Apps with fonts of their own read this and choose a heavier one. The system font stays as it is.
    public var legibilityWeight: LegibilityWeight? {
        get { self[LegibilityWeightKey.self] ?? (_accessibilitySettings.contains(.boldText) ? .bold : .regular) }
        set { self[LegibilityWeightKey.self] = newValue }
    }
    public var accessibilityReduceMotion: Bool { self[AccessibilitySettingsKey.self].contains(.reduceMotion) }
    public var accessibilityReduceTransparency: Bool { self[AccessibilitySettingsKey.self].contains(.reduceTransparency) }
    public var accessibilityDifferentiateWithoutColor: Bool { self[AccessibilitySettingsKey.self].contains(.differentiateWithoutColor) }
    public var accessibilityInvertColors: Bool { false }
    public var accessibilityShowButtonShapes: Bool { self[AccessibilitySettingsKey.self].contains(.buttonShapes) }
    public var accessibilityVoiceOverEnabled: Bool { self[AccessibilitySettingsKey.self].contains(.voiceOver) }
    public var accessibilitySwitchControlEnabled: Bool { false }
}

/// The older way for a presented view to close itself.
public struct PresentationMode {
    public internal(set) var isPresented: Bool
    var action: (() -> Void)?
    public mutating func dismiss() { action?() }
}
extension EnvironmentValues {
    public var presentationMode: Binding<PresentationMode> {
        let isPresented = isPresented, dismiss = dismiss
        return Binding(get: { PresentationMode(isPresented: isPresented) { MainActor.assumeIsolated { dismiss() } } }, set: { _ in })
    }
}
extension View { nonisolated public func environment(_ keyPath: WritableKeyPath<EnvironmentValues, ContentSizeCategory>, _ value: ContentSizeCategory) -> some View { environment(\.dynamicTypeSize, value.size) } }

@MainActor @preconcurrency public protocol NavigationViewStyle {}
public struct DefaultNavigationViewStyle: NavigationViewStyle { public init() {} }
public struct StackNavigationViewStyle: NavigationViewStyle { public init() {} }
public struct DoubleColumnNavigationViewStyle: NavigationViewStyle { public init() {} }
public struct ColumnNavigationViewStyle: NavigationViewStyle {}
extension NavigationViewStyle where Self == DefaultNavigationViewStyle { public static var automatic: Self { .init() } }
extension NavigationViewStyle where Self == StackNavigationViewStyle { public static var stack: Self { .init() } }
extension NavigationViewStyle where Self == ColumnNavigationViewStyle { public static var columns: Self { .init() } }
extension View {
    /// A phone always shows one column.
    nonisolated public func navigationViewStyle<S: NavigationViewStyle>(_ style: S) -> some View { environment(\.navigationViewIsStack, style is StackNavigationViewStyle) }
    nonisolated public func navigationBarTitle(_ title: Text) -> some View { navigationTitle(title) }
    nonisolated public func navigationBarTitle(_ title: LocalizedStringKey) -> some View { navigationTitle(title) }
    @_disfavoredOverload nonisolated public func navigationBarTitle<S: StringProtocol>(_ title: S) -> some View { navigationTitle(title) }
    nonisolated public func navigationBarTitle(_ title: Text, displayMode: NavigationBarItem.TitleDisplayMode) -> some View { navigationTitle(title).navigationBarTitleDisplayMode(displayMode) }
    nonisolated public func navigationBarTitle(_ title: LocalizedStringKey, displayMode: NavigationBarItem.TitleDisplayMode) -> some View { navigationTitle(title).navigationBarTitleDisplayMode(displayMode) }
    @_disfavoredOverload nonisolated public func navigationBarTitle<S: StringProtocol>(_ title: S, displayMode: NavigationBarItem.TitleDisplayMode) -> some View { navigationTitle(title).navigationBarTitleDisplayMode(displayMode) }
    public func navigationBarItems<L: View>(leading: L) -> some View { toolbar { ToolbarItem(placement: .topBarLeading) { leading } } }
    public func navigationBarItems<T: View>(trailing: T) -> some View { toolbar { ToolbarItem(placement: .topBarTrailing) { trailing } } }
    public func navigationBarItems<L: View, T: View>(leading: L, trailing: T) -> some View {
        toolbar {
            ToolbarItem(placement: .topBarLeading) { leading }
            ToolbarItem(placement: .topBarTrailing) { trailing }
        }
    }
}

/// Compiles, and does nothing: there is nothing here to feel.
public struct SensoryFeedback: Equatable, Sendable {
    public enum Weight: Hashable, Sendable { case light, medium, heavy }
    public enum Flexibility: Hashable, Sendable { case rigid, solid, soft }
    let name: String
    public static let success = Self(name: "success"), warning = Self(name: "warning"), error = Self(name: "error"), selection = Self(name: "selection")
    public static let increase = Self(name: "increase"), decrease = Self(name: "decrease"), start = Self(name: "start"), stop = Self(name: "stop")
    public static let alignment = Self(name: "alignment"), levelChange = Self(name: "levelChange"), impact = Self(name: "impact"), pathComplete = Self(name: "pathComplete")
    public static func impact(weight: Weight = .medium, intensity: Double = 1) -> Self { impact }
    public static func impact(flexibility: Flexibility, intensity: Double = 1) -> Self { impact }
}
extension View {
    nonisolated public func sensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T) -> some View { self }
    nonisolated public func sensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T, condition: @escaping (T, T) -> Bool) -> some View { self }
    nonisolated public func sensoryFeedback<T: Equatable>(trigger: T, _ feedback: @escaping (T, T) -> SensoryFeedback?) -> some View { self }
    nonisolated public func sensoryFeedback<T: Equatable>(trigger: T, _ feedback: @escaping () -> SensoryFeedback?) -> some View { self }
}

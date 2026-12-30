import Foundation

// Modifiers for things this simulator does not have, such as a pointer, and a few that only tell assistive apps more. They compile and change nothing.

public struct HoverEffect: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), highlight = Self(name: "highlight"), lift = Self(name: "lift") }
public struct EventModifiers: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let capsLock = Self(rawValue: 1), shift = Self(rawValue: 2), control = Self(rawValue: 4), option = Self(rawValue: 8), command = Self(rawValue: 16), numericPad = Self(rawValue: 32), all = Self(rawValue: 63)
}
public struct KeyEquivalent: Hashable, Sendable, ExpressibleByExtendedGraphemeClusterLiteral {
    public var character: Character
    public init(_ character: Character) { self.character = character }
    public init(extendedGraphemeClusterLiteral value: Character) { character = value }
    public static let `return` = Self("\r"), escape = Self("\u{1B}"), delete = Self("\u{8}"), deleteForward = Self("\u{7F}"), tab = Self("\t"), space = Self(" ")
    public static let upArrow = Self("\u{F700}"), downArrow = Self("\u{F701}"), leftArrow = Self("\u{F702}"), rightArrow = Self("\u{F703}")
}
public struct KeyboardShortcut: Hashable, Sendable {
    public var key: KeyEquivalent, modifiers: EventModifiers
    public init(_ key: KeyEquivalent, modifiers: EventModifiers = .command) { (self.key, self.modifiers) = (key, modifiers) }
    public static let defaultAction = Self(.return, modifiers: []), cancelAction = Self(.escape, modifiers: [])
}
extension EventModifiers: Hashable {}
extension View {
    nonisolated public func hoverEffect(_ effect: HoverEffect = .automatic) -> some View { self }
    nonisolated public func hoverEffect(_ effect: HoverEffect = .automatic, isEnabled: Bool) -> some View { self }
    nonisolated public func hoverEffectDisabled(_ disabled: Bool = true) -> some View { self }
    nonisolated public func listRowHoverEffect(_ effect: HoverEffect?) -> some View { self }
    nonisolated public func listRowHoverEffectDisabled(_ disabled: Bool = true) -> some View { self }
    nonisolated public func onHover(perform action: @escaping (Bool) -> Void) -> some View { self }
    nonisolated public func help(_ text: LocalizedStringKey) -> some View { self }
    nonisolated public func help(_ text: Text) -> some View { self }
    @_disfavoredOverload nonisolated public func help<S: StringProtocol>(_ text: S) -> some View { self }
    nonisolated public func keyboardShortcut(_ key: KeyEquivalent, modifiers: EventModifiers = .command) -> some View { keyboardShortcut(KeyboardShortcut(key, modifiers: modifiers)) }
    nonisolated public func keyboardShortcut(_ shortcut: KeyboardShortcut?) -> some View { effect { $0.shortcut = shortcut } }

    nonisolated public func accessibilityRemoveTraits(_ traits: AccessibilityTraits) -> some View { accessible {
        for (trait, role) in [(AccessibilityTraits.isButton, "button"), (.isHeader, "heading"), (.isImage, "image")] where traits.contains(trait) { $0.removedRoles.insert(role) }
    } }
    nonisolated public func accessibilitySortPriority(_ priority: Double) -> some View { self }
    nonisolated public func accessibilityInputLabels(_ labels: [LocalizedStringKey]) -> some View { self }
    nonisolated public func accessibilityInputLabels(_ labels: [Text]) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityInputLabels<S: StringProtocol>(_ labels: [S]) -> some View { self }
    nonisolated public func accessibilityRespondsToUserInteraction(_ responds: Bool = true) -> some View { self }
    nonisolated public func accessibilityHint(_ hint: Text) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityHint<S: StringProtocol>(_ hint: S) -> some View { self }

    // The older forms.
    nonisolated public func accessibility(label: Text) -> some View { accessibilityLabel(label) }
    nonisolated public func accessibility(value: Text) -> some View { accessibilityValue(value) }
    nonisolated public func accessibility(hint: Text) -> some View { self }
    nonisolated public func accessibility(identifier: String) -> some View { accessibilityIdentifier(identifier) }
    nonisolated public func accessibility(hidden: Bool) -> some View { accessibilityHidden(hidden) }
    nonisolated public func accessibility(addTraits traits: AccessibilityTraits) -> some View { accessibilityAddTraits(traits) }
    nonisolated public func accessibility(removeTraits traits: AccessibilityTraits) -> some View { accessibilityRemoveTraits(traits) }
    nonisolated public func accessibility(sortPriority: Double) -> some View { self }
    nonisolated public func accessibility(inputLabels: [Text]) -> some View { self }
}
extension AccessibilityTraits {
    public static let updatesFrequently = Self(rawValue: 64), playsSound = Self(rawValue: 128), isKeyboardKey = Self(rawValue: 256), isSummaryElement = Self(rawValue: 512), isSearchField = Self(rawValue: 1024)
    public static let startsMediaSession = Self(rawValue: 2048), allowsDirectInteraction = Self(rawValue: 4096), causesPageTurn = Self(rawValue: 8192), isModal = Self(rawValue: 16384), isToggle = Self(rawValue: 32768), isTabBar = Self(rawValue: 65536)
}

// MARK: - Styles and transitions that look the same here

public protocol TextSelectability { static var allowsSelection: Bool { get } }
public struct EnabledTextSelectability: TextSelectability, Sendable { public static let allowsSelection = true }
public struct DisabledTextSelectability: TextSelectability, Sendable { public static let allowsSelection = false }
extension TextSelectability where Self == EnabledTextSelectability { public static var enabled: Self { Self() } }
extension TextSelectability where Self == DisabledTextSelectability { public static var disabled: Self { Self() } }
private struct TextSelectabilityKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isTextSelectable: Bool { get { self[TextSelectabilityKey.self] } set { self[TextSelectabilityKey.self] = newValue } } }
public struct FormStyleKind: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), grouped = Self(name: "grouped"), columns = Self(name: "columns") }
public struct PresentationSizingKind: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), page = Self(name: "page"), form = Self(name: "form"), fitted = Self(name: "fitted") }
public struct ScrollEdgeEffectStyle: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), hard = Self(name: "hard"), soft = Self(name: "soft") }
public struct MatchedGeometryProperties: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let position = Self(rawValue: 1), size = Self(rawValue: 2), frame = Self(rawValue: 3)
}
public struct ContainerBackgroundPlacement: Hashable, Sendable { let name: String; public static let widget = Self(name: "widget"), navigation = Self(name: "navigation"), tabView = Self(name: "tabView"), subscriptionStore = Self(name: "subscriptionStore"), subscriptionStoreHeader = Self(name: "subscriptionStoreHeader"), subscriptionStoreFullHeight = Self(name: "subscriptionStoreFullHeight") }
public struct KeyPress: Sendable {
    public enum Result: Sendable { case handled, ignored }
    public struct Phases: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let down = Self(rawValue: 1), `repeat` = Self(rawValue: 2), up = Self(rawValue: 4), all = Self(rawValue: 7) }
    public let key: KeyEquivalent, characters: String, modifiers: EventModifiers, phase: Phases
}
extension View {
    /// Resting a finger on a text then offers to copy all of it, as on iPhone.
    nonisolated public func textSelection<S: TextSelectability>(_ selectability: S) -> some View { environment(\.isTextSelectable, S.allowsSelection) }
    nonisolated public func formStyle(_ style: FormStyleKind) -> some View { self }
    nonisolated public func presentationSizing(_ sizing: PresentationSizingKind) -> some View { self }
    nonisolated public func listSectionSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View { self }
    nonisolated public func containerBackground<S: ShapeStyle>(_ style: S, for placement: ContainerBackgroundPlacement) -> some View { modifier(ContainerBackground(placement: placement, background: Rectangle().fill(style))) }
    nonisolated public func containerBackground<V: View>(for placement: ContainerBackgroundPlacement, alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { modifier(ContainerBackground(placement: placement, alignment: alignment, background: content().ignoresSafeArea())) }
}

/// A widget's background goes behind its margins too, so the widget's frame collects it. Elsewhere it lies right behind the view.
private struct ContainerBackground<Background: View>: ViewModifier {
    let placement: ContainerBackgroundPlacement, alignment: Alignment, background: Background
    @Environment(\.containerBackgroundsAreCollected) private var collected
    init(placement: ContainerBackgroundPlacement, alignment: Alignment = .center, background: Background) { self.placement = placement; self.alignment = alignment; self.background = background }
    func body(content: Content) -> some View {
        if collected && placement == .widget { content.preference(key: ContainerBackgroundKey.self, value: AnyView(ZStack(alignment: alignment) { background })) } else { content.background(alignment: alignment) { background } }
    }
}
@_spi(Host) public struct ContainerBackgroundKey: PreferenceKey {
    public static var defaultValue: AnyView? { nil }
    public static func reduce(value: inout AnyView?, nextValue: () -> AnyView?) { value = value ?? nextValue() }
}
private struct CollectedKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct LuminanceKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    @_spi(Host) public var containerBackgroundsAreCollected: Bool { get { self[CollectedKey.self] } set { self[CollectedKey.self] = newValue } }
    /// Whether the screen is dimmed, as with an always-on display. Never, unless an app sets it.
    public var isLuminanceReduced: Bool { get { self[LuminanceKey.self] } set { self[LuminanceKey.self] = newValue } }
}

// MARK: - Windows, of which there is only one

public struct WindowResizability: Sendable { public static var automatic: Self { Self() }; public static var contentSize: Self { Self() }; public static var contentMinSize: Self { Self() } }
/// Does nothing: the app has one window, as on an iPhone.
@MainActor public struct OpenWindowAction {
    public func callAsFunction(id: String) {}
    public func callAsFunction<D: Codable & Hashable>(value: D) {}
    public func callAsFunction<D: Codable & Hashable>(id: String, value: D) {}
}
@MainActor public struct DismissWindowAction {
    public func callAsFunction() {}
    public func callAsFunction(id: String) {}
    public func callAsFunction<D: Codable & Hashable>(value: D) {}
}
extension EnvironmentValues {
    @MainActor public var openWindow: OpenWindowAction { OpenWindowAction() }
    @MainActor public var dismissWindow: DismissWindowAction { DismissWindowAction() }
    public var supportsMultipleWindows: Bool { false }
}
extension Scene {
    public func defaultSize(width: CGFloat, height: CGFloat) -> some Scene { self }
    public func defaultSize(_ size: CGSize) -> some Scene { self }
    public func windowResizability(_ resizability: WindowResizability) -> some Scene { self }
}
extension VerticalEdge {
    public struct Set: OptionSet, Sendable {
        public let rawValue: Int8
        public init(rawValue: Int8) { self.rawValue = rawValue }
        public static let top = Self(rawValue: 1), bottom = Self(rawValue: 2), all = Self(rawValue: 3)
    }
}

// MARK: - Smaller choices that are not followed yet

public struct MenuOrder: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), priority = Self(name: "priority"), fixed = Self(name: "fixed") }
extension View {
    nonisolated public func menuOrder(_ order: MenuOrder) -> some View { self }
    /// Every width of the system font is drawn as the standard one.
    nonisolated public func fontWidth(_ width: Font.Width?) -> some View { self }
}
extension Font {
    public struct Width: Hashable, Sendable {
        public var value: CGFloat
        public init(_ value: CGFloat) { self.value = value }
        public static let compressed = Self(-0.3), condensed = Self(-0.2), standard = Self(0), expanded = Self(0.2)
    }
    public func width(_ width: Width) -> Font { self }
}
extension Text { nonisolated public func fontWidth(_ width: Font.Width?) -> Text { self } }

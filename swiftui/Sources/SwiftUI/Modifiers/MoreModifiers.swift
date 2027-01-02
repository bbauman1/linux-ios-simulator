import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#endif
#if canImport(CoreTransferable)
import CoreTransferable
#endif

// Smaller modifiers. The ones that return the view as it is ask for something this simulator does not have, or does not follow yet.

public enum HoverPhase: Equatable, Sendable { case active(CGPoint), ended }
public struct ToolbarRole: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), navigationStack = Self(name: "navigationStack"), browser = Self(name: "browser"), editor = Self(name: "editor") }
public struct SpringLoadingBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), enabled = Self(name: "enabled"), disabled = Self(name: "disabled") }
public struct WritingToolsBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), complete = Self(name: "complete"), limited = Self(name: "limited"), disabled = Self(name: "disabled") }
public struct AccessibilityZoomGestureAction: Sendable { public enum Direction: Hashable, Sendable { case zoomIn, zoomOut }; public let direction: Direction, location: UnitPoint, point: CGPoint }
public struct AccessibilityActionCategory: Hashable, Sendable { let name: String; public static let `default` = Self(name: "default"), edit = Self(name: "edit"); public init(_ name: Text) { self.name = "custom" }; init(name: String) { self.name = name } }
extension View {
    /// Moves and changes of size are always animated for a view and what is in it together.
    /// What is inside moves along with this view as one, and only changes of place within it are animated by themselves.
    nonisolated public func geometryGroup() -> some View { modifyItems { GeometryGroupItem($0, id: $1, env: $2) } }
    nonisolated public func onContinuousHover(coordinateSpace: CoordinateSpace = .local, perform action: @escaping (HoverPhase) -> Void) -> some View { self }
    nonisolated public func onContinuousHover(coordinateSpace: some CoordinateSpaceProtocol, perform action: @escaping (HoverPhase) -> Void) -> some View { self }
    /// Matters in wide windows, where an editor has its title at the leading end and its secondary actions in the middle.
    nonisolated public func toolbarRole(_ role: ToolbarRole) -> some View { transformPreference(BarKey.self) { $0.isEditor = role == .editor } }
    /// A menu that opens from the small title of a screen.
    nonisolated public func toolbarTitleMenu<C: View>(@ViewBuilder content: () -> C) -> some View { let menu = AnyView(content()); return transformPreference(BarKey.self) { $0.titleMenu = menu } }
    nonisolated public func defersSystemGestures(on edges: Edge.Set) -> some View { self }
    nonisolated public func springLoadingBehavior(_ behavior: SpringLoadingBehavior) -> some View { environment(\.springLoadingBehavior, behavior) }
    nonisolated public func writingToolsBehavior(_ behavior: WritingToolsBehavior) -> some View { environment(\.writingToolsBehavior, behavior) }
    nonisolated public func allowsTightening(_ flag: Bool) -> some View { environment(\.allowsTightening, flag) }
    nonisolated public func invalidatableContent(_ invalidatable: Bool = true) -> some View { self }
    nonisolated public func handlesExternalEvents(preferring: Set<String>, allowing: Set<String>) -> some View { self }
    #if canImport(FoundationAdditions)
    /// The activity is the app's current one while the view is shown. Nothing here continues it on another device.
    nonisolated public func userActivity(_ activityType: String, isActive: Bool = true, _ update: @escaping (NSUserActivity) -> Void) -> some View { modifier(UserActivityModifier(type: activityType, update: isActive ? update : nil)) }
    nonisolated public func userActivity<P>(_ activityType: String, element: P?, _ update: @escaping (P, NSUserActivity) -> Void) -> some View {
        modifier(UserActivityModifier(type: activityType, update: element.map { element in { update(element, $0) } }))
    }
    #endif
    /// Under the title, from iOS 26 on.
    nonisolated public func navigationSubtitle(_ subtitle: Text) -> some View { transformPreference(BarKey.self) { $0.subtitle = subtitle } }
    nonisolated public func navigationSubtitle(_ subtitle: LocalizedStringKey) -> some View { navigationSubtitle(Text(subtitle)) }
    @_disfavoredOverload nonisolated public func navigationSubtitle<S: StringProtocol>(_ subtitle: S) -> some View { navigationSubtitle(Text(subtitle)) }
    nonisolated public func dialogIcon(_ icon: Image?) -> some View { self }
    /// Sets the field that has the keyboard when the view appears.
    nonisolated public func defaultFocus<V: Hashable>(_ binding: FocusState<V>.Binding, _ value: V, priority: DefaultFocusEvaluationPriority = .automatic) -> some View { onAppear { binding.wrappedValue = value } }
}
public struct DefaultFocusEvaluationPriority: Sendable { public static let automatic = Self(), userInitiated = Self() }
extension Scene {
    public func handlesExternalEvents(matching conditions: Set<String>) -> some Scene { self }
}

// MARK: - Lists

public struct ListSectionSpacing: Sendable {
    let points: CGFloat?
    public static let `default` = Self(points: nil), compact = Self(points: 12)
    public static func custom(_ spacing: CGFloat) -> Self { Self(points: spacing) }
}
public enum Prominence: Hashable, Sendable { case standard, increased }
private struct SectionSpacingKey: EnvironmentKey { static var defaultValue: CGFloat? { nil } }
private struct ProminenceKey: EnvironmentKey { static var defaultValue: Prominence { .standard } }
extension EnvironmentValues {
    var listSectionSpacing: CGFloat? { get { self[SectionSpacingKey.self] } set { self[SectionSpacingKey.self] = newValue } }
    public var headerProminence: Prominence { get { self[ProminenceKey.self] } set { self[ProminenceKey.self] = newValue } }
}
extension View {
    /// For a list, or for one section in it. Between two sections the smaller value counts.
    nonisolated public func listSectionSpacing(_ spacing: ListSectionSpacing) -> some View { environment(\.listSectionSpacing, spacing.points).trait { $0.list.sectionSpacing = spacing.points } }
    nonisolated public func listSectionSpacing(_ spacing: CGFloat) -> some View { listSectionSpacing(.custom(spacing)) }
    nonisolated public func headerProminence(_ prominence: Prominence) -> some View { environment(\.headerProminence, prominence) }
}

// MARK: - Seeing a view while scrolling

extension View {
    /// Runs when so much of the view comes into the window or leaves it. Parts of the window under bars count as seen.
    nonisolated public func onScrollVisibilityChange(threshold: Double = 0.5, _ action: @escaping (Bool) -> Void) -> some View { modifier(VisibilityReporter(threshold: threshold, action: action)) }
}
private struct VisibilityReporter: ViewModifier {
    let threshold: Double, action: (Bool) -> Void
    @Environment(\.editing) private var editing
    @State private var wasSeen = false
    func body(content: Content) -> some View {
        let window = CGRect(origin: .zero, size: editing?.host.size ?? .zero)
        content.onGeometryChange(for: Bool.self) { [threshold] proxy in
            let frame = proxy.frame(in: .global)
            var seen = frame.intersection(window)
            // What a scroll view cuts off isn't seen, though it may lie inside the window.
            if let shown = proxy.bounds(of: .scrollView) { seen = seen.intersection(shown.offsetBy(dx: frame.minX, dy: frame.minY)) }
            guard !seen.isNull, frame.width > 0, frame.height > 0 else { return false }
            return seen.width * seen.height >= frame.width * frame.height * threshold && seen.width * seen.height > 0
        } action: { isSeen in
            guard isSeen != wasSeen else { return }
            wasSeen = isSeen
            action(isSeen)
        }
    }
}

// MARK: - Text

extension Text {
    public struct Scale: Hashable, Sendable { let name: String; public static let `default` = Self(name: "default"), secondary = Self(name: "secondary") }
    nonisolated public func allowsTightening(_ flag: Bool) -> Text { self }
    /// Secondary text is smaller and a little heavier, such as the AM or PM of a clock.
    nonisolated public func textScale(_ scale: Scale, isEnabled: Bool = true) -> Text { isEnabled ? with(.scale(scale)) : self }
}
public struct TypesettingLanguage: Sendable {
    public static let automatic = Self()
    public static func explicit(_ language: Locale.Language) -> Self { Self() }
}
extension View {
    nonisolated public func typesettingLanguage(_ language: TypesettingLanguage, isEnabled: Bool = true) -> some View { self }
    nonisolated public func typesettingLanguage(_ language: Locale.Language, isEnabled: Bool = true) -> some View { self }
}

// MARK: - Groups of buttons

public struct ControlGroup<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    /// The label is only shown where there is no room for the buttons, and on the button of a menu.
    public init<C: View, L: View>(@ViewBuilder content: () -> C, @ViewBuilder label: () -> L) where Content == LabeledControlGroupContent<C, L> { self.content = LabeledControlGroupContent(content: content(), label: label()) }
    public init<C: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Text> { self.content = LabeledControlGroupContent(content: content(), label: Text(title)) }
    @_disfavoredOverload public init<C: View, S: StringProtocol>(_ title: S, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, Text> { self.content = LabeledControlGroupContent(content: content(), label: Text(title)) }
    @Environment(\.controlGroupStyle) private var style
    public var body: some View {
        let configuration = ControlGroupStyleConfiguration(content: StyleContent(view: AnyView(content)), label: StyleContent(view: (content as? any HasGroupLabel)?.groupLabel ?? AnyView(EmptyView())))
        if let make = style.make { make(configuration) } else { GroupLook(kind: style.kind, configuration: configuration) }
    }
}
private struct GroupLook: View {
    let kind: AnyControlGroupStyle.Kind, configuration: ControlGroupStyleConfiguration
    @Environment(\.isInMenu) private var isInMenu
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        switch kind {
        // The choices of these show when the control is pressed, and in a menu in a menu of their own.
        case .menu: Menu { configuration.content } label: { configuration.label }
        case .compactMenu: Menu { MenuColumns(content: configuration.content) } label: { configuration.label }
        case .automatic: if isInMenu { MenuColumns(content: configuration.content) } else { row }
        }
    }
    private var row: some View {
        // Measured with test app 16. On iOS 27.2 it is a capsule without lines. It is drawn a point taller than the room it takes.
        ChildrenReader(configuration.content.buttonStyle(ControlGroupButtonStyle())) { children in
            HStack(spacing: 0) {
                ForEach(children) { child in
                    if !usesGlass, child.id != children.first?.id { Color.adaptive(0xD6D6D9, 0x3D3D42).frame(width: 1, height: 18).clipShape(Capsule()) }
                    child
                }
            }
        }
        .frame(height: 32).background(Color.tertiaryFill, in: RoundedRectangle(cornerRadius: usesGlass ? 16 : 9)).padding(.bottom, -1)
    }
}
/// Labels show only their icon, and the buttons share the width.
private struct ControlGroupButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.labelStyle(ControlGroupLabelStyle()).font(.system(size: 13, weight: .medium)).lineLimit(1)
            .foregroundStyle(!isEnabled ? Color.primary.opacity(0.3) : configuration.role == .destructive ? .red : .primary)
            .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle()).opacity(configuration.isPressed ? 0.3 : 1)
    }
}
private struct ControlGroupLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.icon.font(.system(size: 17)) }
}
@MainActor private protocol HasGroupLabel { var groupLabel: AnyView { get } }
public struct LabeledControlGroupContent<Content: View, Label: View>: View, HasGroupLabel {
    let content: Content, label: Label
    public var body: some View { content }
    fileprivate var groupLabel: AnyView { AnyView(label) }
}
public struct ControlGroupStyleConfiguration {
    public typealias Content = StyleContent
    public typealias Label = StyleContent
    public let content: Content, label: Label
}
extension ControlGroup where Content == ControlGroupStyleConfiguration.Content {
    /// The group that a style changes, as the style around it draws it.
    nonisolated public init(_ configuration: ControlGroupStyleConfiguration) { content = configuration.content }
}
@MainActor @preconcurrency public protocol ControlGroupStyle {
    associatedtype Body: View
    typealias Configuration = ControlGroupStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
private protocol BuiltInControlGroupStyle { var kind: AnyControlGroupStyle.Kind { get } }
struct AnyControlGroupStyle {
    enum Kind { case automatic, menu, compactMenu }
    var kind = Kind.automatic
    var make: (@MainActor (ControlGroupStyleConfiguration) -> AnyView)?
}
private struct ControlGroupStyleBody<S: ControlGroupStyle>: View {
    var box: StyleBox<S>
    let configuration: ControlGroupStyleConfiguration
    // A group inside the style has the standard look.
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.controlGroupStyle, AnyControlGroupStyle()) }
}
private struct ControlGroupStyleKey: EnvironmentKey { static var defaultValue: AnyControlGroupStyle { AnyControlGroupStyle() } }
extension EnvironmentValues { var controlGroupStyle: AnyControlGroupStyle { get { self[ControlGroupStyleKey.self] } set { self[ControlGroupStyleKey.self] = newValue } } }
public struct AutomaticControlGroupStyle: ControlGroupStyle, BuiltInControlGroupStyle { public nonisolated init() {}; var kind: AnyControlGroupStyle.Kind { .automatic }; public func makeBody(configuration: Configuration) -> some View { GroupLook(kind: kind, configuration: configuration) } }
public struct NavigationControlGroupStyle: ControlGroupStyle, BuiltInControlGroupStyle { public nonisolated init() {}; var kind: AnyControlGroupStyle.Kind { .automatic }; public func makeBody(configuration: Configuration) -> some View { GroupLook(kind: kind, configuration: configuration) } }
public struct MenuControlGroupStyle: ControlGroupStyle, BuiltInControlGroupStyle { public nonisolated init() {}; var kind: AnyControlGroupStyle.Kind { .menu }; public func makeBody(configuration: Configuration) -> some View { GroupLook(kind: kind, configuration: configuration) } }
public struct CompactMenuControlGroupStyle: ControlGroupStyle, BuiltInControlGroupStyle { public nonisolated init() {}; var kind: AnyControlGroupStyle.Kind { .compactMenu }; public func makeBody(configuration: Configuration) -> some View { GroupLook(kind: kind, configuration: configuration) } }
public struct PaletteControlGroupStyle: ControlGroupStyle, BuiltInControlGroupStyle { public nonisolated init() {}; var kind: AnyControlGroupStyle.Kind { .automatic }; public func makeBody(configuration: Configuration) -> some View { GroupLook(kind: kind, configuration: configuration) } }
extension ControlGroupStyle where Self == PaletteControlGroupStyle { public static var palette: Self { .init() } }
extension ControlGroupStyle where Self == AutomaticControlGroupStyle { public static var automatic: Self { .init() } }
extension ControlGroupStyle where Self == NavigationControlGroupStyle { public static var navigation: Self { .init() } }
extension ControlGroupStyle where Self == MenuControlGroupStyle { public static var menu: Self { .init() } }
extension ControlGroupStyle where Self == CompactMenuControlGroupStyle { public static var compactMenu: Self { .init() } }
extension View {
    nonisolated public func controlGroupStyle<S: ControlGroupStyle>(_ style: S) -> some View {
        changeEnvironment(\.controlGroupStyle, by: style) { $0 = (style as? any BuiltInControlGroupStyle).map { AnyControlGroupStyle(kind: $0.kind) } ?? AnyControlGroupStyle { AnyView(ControlGroupStyleBody(box: StyleBox(style: style), configuration: $0)) } }
    }
}

public struct RenameAction { let action: () -> Void; public func callAsFunction() { action() } }
private struct RenameKey: EnvironmentKey { static var defaultValue: RenameAction? { nil } }
extension EnvironmentValues { public var rename: RenameAction? { get { self[RenameKey.self] } set { self[RenameKey.self] = newValue } } }
extension View {
    nonisolated public func renameAction(_ action: @escaping () -> Void) -> some View { environment(\.rename, RenameAction(action: action)) }
    nonisolated public func renameAction(_ isFocused: FocusState<Bool>.Binding) -> some View { renameAction { isFocused.wrappedValue = true } }
}
public struct RenameButton<Label: View>: View {
    @Environment(\.rename) private var rename
    public init() where Label == SwiftUI.Label<Text, Image> {}
    public var body: some View { Button { rename?() } label: { SwiftUI.Label("Rename", systemImage: "pencil") }.disabled(rename == nil) }
}

// MARK: - Values kept for a window

/// Kept like `AppStorage`, in defaults of its own.
@propertyWrapper public struct SceneStorage<Value>: DynamicProperty {
    private var base: AppStorage<Value>
    static var store: UserDefaults? { UserDefaults(suiteName: "SwiftUI.SceneStorage") }
    init(_ base: AppStorage<Value>) { self.base = base }
    public var wrappedValue: Value { get { base.wrappedValue } nonmutating set { base.wrappedValue = newValue } }
    public var projectedValue: Binding<Value> { base.projectedValue }
    public init(wrappedValue: Value, _ key: String) where Value: _AppStorageValue { base = AppStorage(wrappedValue: wrappedValue, key, store: Self.store) }
    public init(wrappedValue: Value, _ key: String) where Value: RawRepresentable, Value.RawValue: _AppStorageValue { base = AppStorage(wrappedValue: wrappedValue, key, store: Self.store) }
    public init<V: _AppStorageValue>(_ key: String) where Value == V? { base = AppStorage(key, store: Self.store) }
    public init<R: RawRepresentable>(_ key: String) where Value == R?, R.RawValue: _AppStorageValue { base = AppStorage(key, store: Self.store) }
}
extension SceneStorage: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) { base.install(slot, node: node, env: env) }
}
extension SceneStorage: ViewValueComparable { static var isFilledIn: Bool { true }; func isSameViewValue(as other: Any) -> Bool { (other as? Self).map { base.isSameViewValue(as: $0.base) } ?? false } }

// MARK: - Pasting

/// Gives the app what was copied, without asking.
public struct PasteButton: View {
    let read: @MainActor () -> Void
    #if canImport(CoreTransferable)
    /// The clipboard has text, and what `copyable` put there.
    public init<T: Transferable>(payloadType: T.Type, onPaste: @escaping ([T]) -> Void) {
        read = { let items = CopiedItems.read(T.self); if !items.isEmpty { onPaste(items) } }
    }
    /// Without anything of these types on the clipboard, a tap does nothing. The button doesn't turn gray for it.
    public init(supportedContentTypes: [UTType], payloadAction: @escaping ([NSItemProvider]) -> Void) {
        read = { let items = CopiedItems.providers(for: supportedContentTypes); if !items.isEmpty { payloadAction(items) } }
    }
    #endif
    public var body: some View { Button { read() } label: { Label("Paste", systemImage: "doc.on.clipboard") }.buttonStyle(.borderedProminent) }
}

// MARK: - Focus and dynamic range

extension View {
    /// There is no remote or keyboard that moves the focus from group to group.
    nonisolated public func focusSection() -> some View { self }
    nonisolated public func focusScope(_ namespace: Namespace.ID) -> some View { self }
    nonisolated public func focusEffectDisabled(_ disabled: Bool = true) -> some View { transformEnvironment(\.isFocusEffectEnabled) { $0 = $0 && !disabled } }
    nonisolated public func prefersDefaultFocus(_ prefersDefaultFocus: Bool = true, in namespace: Namespace.ID) -> some View { self }
    /// Colors brighter than white are not shown.
    nonisolated public func allowedDynamicRange(_ range: Image.DynamicRange?) -> some View { environment(\.allowedDynamicRange, range) }
    nonisolated public func materialActiveAppearance(_ appearance: MaterialActiveAppearance) -> some View { environment(\.materialActiveAppearance, appearance) }
    /// A phone has no sidebar that would show them.
    nonisolated public func sectionActions<C: View>(@ViewBuilder content: () -> C) -> some View { let actions = AnyView(content()); return trait { $0.sectionActions = actions }.transformPreference(TabItemKey.self) { for i in $0.indices { $0[i].section?.actions = actions } } }
}
extension Image {
    public struct DynamicRange: Hashable, Sendable { let name: String; public static let standard = Self(name: "standard"), constrainedHigh = Self(name: "constrainedHigh"), high = Self(name: "high") }
    nonisolated public func allowedDynamicRange(_ range: DynamicRange?) -> Image { self }
}
public struct MaterialActiveAppearance: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), active = Self(name: "active"), inactive = Self(name: "inactive"), matchWindow = Self(name: "matchWindow") }

import Foundation

public struct ButtonRole: Equatable, Sendable {
    let name: String
    public static let destructive = Self(name: "destructive"), cancel = Self(name: "cancel"), close = Self(name: "close"), confirm = Self(name: "confirm")
}
/// Type-erased content that a style receives.
public struct StyleContent: View {
    let view: AnyView
    public var body: some View { view }
}
/// Several views in a button's label lie side by side, and the style draws one button around them. Menus read them one by one.
private struct InARow<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content
    func makeNode(_ context: NodeContext) -> Node { InARowNode<Content>(context) }
}
private final class InARowNode<Content: View>: Node {
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        var env = env
        env.stackAxis = .horizontal
        child = reconcile(child, apart { look(view, as: InARow<Content>.self) { $0.pointee.content as any View } }, env)
    }
    override func makeItems() -> [LayoutItem] {
        let items = super.makeItems()
        return items.count < 2 || env.isInMenu ? items : [LayoutContainerItem(id: host.itemID(id, 0), layout: HStackLayout(), items: items, env: env)]
    }
}
public struct ButtonStyleConfiguration {
    public typealias Label = StyleContent
    public let role: ButtonRole?, label: Label, isPressed: Bool
}
public struct PrimitiveButtonStyleConfiguration {
    public typealias Label = StyleContent
    public let role: ButtonRole?, label: Label
    let action: () -> Void
    public func trigger() { action() }
}
@MainActor @preconcurrency
public protocol ButtonStyle {
    associatedtype Body: View
    typealias Configuration = ButtonStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
@MainActor @preconcurrency
public protocol PrimitiveButtonStyle {
    associatedtype Body: View
    typealias Configuration = PrimitiveButtonStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}

/// Holds a style so that its own `@Environment` and `@State` properties work.
struct StyleBox<Style>: DynamicPropertyBox { var style: Style }
private struct PressStyleBody<S: ButtonStyle>: View {
    var box: StyleBox<S>
    let configuration: ButtonStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration) }
}
private struct PressStyleAdapter<S: ButtonStyle>: PrimitiveButtonStyle {
    let style: S
    func makeBody(configuration: Configuration) -> some View { PressableButton(style: style, configuration: configuration) }
}
/// A button that a style draws, with its pressed look.
struct PressableButton<S: ButtonStyle>: View {
    let style: S, configuration: PrimitiveButtonStyleConfiguration
    @State private var isPressed = false
    @Environment(\.showsMenu) private var showsMenu
    @Environment(\.isInBar) private var isInBar
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        // In the bars of iOS 18, destructive buttons aren't red.
        PressStyleBody(box: StyleBox(style: style), configuration: .init(role: isInBar && !usesGlass && S.self == BorderlessLook.self ? nil : configuration.role, label: configuration.label, isPressed: isPressed || showsMenu))
            .environment(\.isInButton, true)
            .buttonBehavior(configuration.action) { isPressed = $0 }
    }
}
private struct FillsRowKey: EnvironmentKey { static var defaultValue: Bool { true } }
extension EnvironmentValues {
    /// Whether a list row passes its taps to the button. Not when the button has a style of its own.
    var buttonFillsRow: Bool { get { self[FillsRowKey.self] } set { self[FillsRowKey.self] = newValue } }
}
private struct InButtonKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isInButton: Bool { get { self[InButtonKey.self] } set { self[InButtonKey.self] = newValue } } }
private struct TriggerStyleBody<S: PrimitiveButtonStyle>: View {
    var box: StyleBox<S>
    /// The style around the one that draws, which `Button(configuration)` uses.
    let outer: AnyButtonStyle?
    let configuration: PrimitiveButtonStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.buttonStyle, outer) }
}
extension View {
    func buttonBehavior(_ action: @escaping () -> Void, onPress: ((Bool) -> Void)? = nil) -> some View {
        modifyItems { base, id, env in
            let interaction = Interaction()
            interaction.isEnabled = env.isEnabled
            interaction.onTap = action
            interaction.onPress = onPress
            interaction.fillsRow = env.buttonFillsRow
            return EffectItem(base, id: id, env: env) {
                $0.interaction = interaction
                $0.accessibility = AccessibilityProperties(element: .combineChildren, role: "button", isDisabled: !env.isEnabled)
            }
        }
    }
}

// The system's styles are primitive ones, as Apple's are, so that `some PrimitiveButtonStyle` accepts `.plain`.
public struct PlainButtonStyle: PrimitiveButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { PressableButton(style: PlainLook(), configuration: configuration) }
}
/// The same for the system's own rows, which respond as a whole.
struct PlainRowButtonStyle: PrimitiveButtonStyle { func makeBody(configuration: Configuration) -> some View { PlainButtonStyle().makeBody(configuration: configuration) } }
extension PrimitiveButtonStyle where Self == PlainRowButtonStyle { static var plainRow: Self { .init() } }
private struct PlainLook: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    /// Disabled, all of the label is at half strength, also colors that the app chose. Measured on iOS 27.2.
    func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(!isEnabled ? 0.5 : configuration.isPressed ? 0.75 : 1) }
}
public struct BorderlessButtonStyle: PrimitiveButtonStyle {
    public init() {}
    init(isRow: Bool) { self.isRow = isRow }
    /// A button in a list that names no style: its lines start at the leading edge.
    var isRow = false
    public func makeBody(configuration: Configuration) -> some View { PressableButton(style: BorderlessLook(isRow: isRow), configuration: configuration) }
}
private struct BorderlessLook: ButtonStyle {
    let isRow: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.appForeground) private var own
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isInBar) private var isInBar
    @Environment(\.barRow) private var barRow
    @Environment(\.barButtonSize) private var barSize
    /// A color that the app sets around the button wins over the tint, but not for the icon of a label in a glass bar.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .centersLines(!isRow)
            .environment(\.barIconStyle, own != nil && isEnabled && usesGlass && isInBar ? AnyShapeStyle(TintShapeStyle()) : nil)
            // Unlike a plain button's, its label also takes touches between its parts, unless the app gave it a shape.
            .effect { if !$0.hasOwnShape { $0.contentShape = Path($0.bounds) } }
            .buttonForeground(own, isEnabled ? (configuration.role == .destructive ? AnyShapeStyle(Color.red.steady) : AnyShapeStyle(LabelTintShapeStyle())) : AnyShapeStyle(DisabledLabelStyle()))
            .opacity(configuration.isPressed ? 0.2 : 1)
            // In a stack in a bar of iOS 27.2, texts keep their distance.
            .modifyItems { [inStack = barRow == .stack, atTop = barSize <= 44] in
                guard inStack else { return $0 }
                let side: CGFloat = $0.traits.textLeading != nil ? (atTop ? 12 : 11) : atTop ? 2 : 1
                return PaddingItem($0, id: $1, env: $2, insets: EdgeInsets(top: 0, leading: side, bottom: 0, trailing: side))
            }
    }
}
private extension View {
    /// The app's color, or the button's, which only the label has and nothing that is presented from inside it.
    func buttonForeground(_ own: AnyShapeStyle?, _ standard: AnyShapeStyle) -> some View {
        let style: AnyShapeStyle = own ?? { var style = standard; style.isButtons = true; return style }()
        return environment(\.foregroundStyle, style)
    }
}
extension View {
    /// The lines of a button's label are centered, whatever is set around the button, except in plain buttons, an app's own styles
    /// and rows of lists. Measured on iOS 18.0 and 27.2 (page button-lines of test app 18).
    func centersLines(_ isCentered: Bool = true) -> some View { changeEnvironment(\.multilineTextAlignment, by: isCentered) { if isCentered { $0 = .center } } }
}
private extension RenderNode {
    /// Whether the view, inside the nodes that its modifiers add, was given a shape for touches.
    var hasOwnShape: Bool { contentShape != nil || children.contains { $0.frame == bounds && $0.hasOwnShape } }
}
private struct BarIconStyleKey: EnvironmentKey { static var defaultValue: AnyShapeStyle? { nil } }
extension EnvironmentValues { var barIconStyle: AnyShapeStyle? { get { self[BarIconStyleKey.self] } set { self[BarIconStyleKey.self] = newValue } } }
public struct DefaultButtonStyle: PrimitiveButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { BorderlessButtonStyle().makeBody(configuration: configuration) }
}
public enum ControlSize: Hashable, CaseIterable, Sendable { case mini, small, regular, large, extraLarge }
extension ControlSize {
    var isSmall: Bool { self == .small || self == .mini }
    /// The room around the label of a filled button.
    var buttonPadding: EdgeInsets {
        switch self {
        case .large, .extraLarge: EdgeInsets(top: 15, leading: 20, bottom: 15, trailing: 20)
        case .regular: EdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12)
        case .small, .mini: EdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10)
        }
    }
}
extension View {
    /// Small filled buttons are in the style subheadline, unless the app names a font.
    func buttonFont(_ size: ControlSize) -> some View { changeEnvironment(\.font, by: size.isSmall) { if size.isSmall, $0 == nil { $0 = .subheadline } } }
}
private struct ControlSizeKey: EnvironmentKey { static var defaultValue: ControlSize { .regular } }
extension EnvironmentValues { public var controlSize: ControlSize { get { self[ControlSizeKey.self] } set { self[ControlSizeKey.self] = newValue } } }
extension View { nonisolated public func controlSize(_ size: ControlSize) -> some View { environment(\.controlSize, size) } }

public struct ButtonBorderShape: Equatable, Sendable {
    enum Kind: Equatable { case automatic, capsule, circle, rounded(CGFloat?) }
    let kind: Kind
    /// The taller a button is, the rounder. Measured from 28 to 110 points, for all sizes and fonts (page button-corners of test app 18).
    static func radius(height: CGFloat) -> CGFloat { (height * 0.175).rounded(.up) }
    public static let automatic = Self(kind: .automatic), capsule = Self(kind: .capsule), circle = Self(kind: .circle), roundedRectangle = Self(kind: .rounded(nil))
    public static func roundedRectangle(radius: CGFloat) -> Self { Self(kind: .rounded(radius)) }
}
extension Shape where Self == ButtonBorderShape {
    /// The shape of the button that the view is in.
    public static var buttonBorder: ButtonBorderShape { .automatic }
}
extension ButtonBorderShape: InsettableShape {
    public func path(in rect: CGRect) -> Path {
        switch kind {
        case .automatic, .rounded(nil): RoundedRectangle(cornerRadius: Self.radius(height: rect.height)).path(in: rect)
        case .rounded(let radius?): RoundedRectangle(cornerRadius: radius).path(in: rect)
        case .capsule: Capsule().path(in: rect)
        case .circle: Circle().path(in: rect)
        }
    }
    public func inset(by amount: CGFloat) -> some InsettableShape { _InsetShape(base: self, amount: amount) }
}
private struct BorderShapeKey: EnvironmentKey { static var defaultValue: ButtonBorderShape { .automatic } }
extension EnvironmentValues { public var buttonBorderShape: ButtonBorderShape { get { self[BorderShapeKey.self] } set { self[BorderShapeKey.self] = newValue } } }
extension View { nonisolated public func buttonBorderShape(_ shape: ButtonBorderShape) -> some View { environment(\.buttonBorderShape, shape) } }

/// Disabled ones are measured on iOS 18.0 and 27.2 with test app 18.
struct FilledButtonBody: View {
    let configuration: ButtonStyleConfiguration, isProminent: Bool
    @Environment(\.appForeground) private var own
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var size
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tint) private var ownTint
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.buttonBorderShape) private var border
    @Environment(\.buttonIsFlexible) private var isFlexible
    @Environment(\.surface) private var surface
    var body: some View {
        // Next to glass, buttons are capsules, and so are small ones.
        let padding = size.buttonPadding, shape = border.kind == .automatic && (usesGlass || size.isSmall) ? .capsule : border
        let tint = configuration.role == .destructive ? AnyShapeStyle(Color.red.steady) : AnyShapeStyle(TintShapeStyle())
        let label = own ?? (isEnabled ? (isProminent ? AnyShapeStyle(Color.white) : tint) : AnyShapeStyle(DisabledLabelStyle()))
        let fill = !isEnabled ? AnyShapeStyle(Color.secondaryFill) : isProminent ? (configuration.role == .destructive ? tint : AnyShapeStyle(ProminentTintShapeStyle())) : ownTint.map { !$0.isAccent } == true || configuration.role == .destructive ? AnyShapeStyle(_OpacityShapeStyle(base: tint, value: 0.15)) : AnyShapeStyle(surface != nil ? Color.adaptive(0xFFFFFF, 0x000000, 0.6, 0.5) : Color.secondaryFill)
        configuration.label
            .centersLines().buttonFont(size)
            .frame(maxWidth: isFlexible ? .infinity : nil)
            .buttonForeground(own, label)
            .opacity(!isEnabled ? 0.75 : !configuration.isPressed ? 1 : isProminent ? 0.72 : scheme == .dark ? 0.8 : 0.55)
            .padding(padding)
            .background(Color.white.opacity(!configuration.isPressed ? 0 : isProminent ? 0.24 : scheme == .dark ? 0.06 : 0), in: shape)
            .background(fill, in: shape)
    }
}
private struct FilledLook: ButtonStyle {
    let isProminent: Bool
    func makeBody(configuration: Configuration) -> some View { FilledButtonBody(configuration: configuration, isProminent: isProminent) }
}
public struct BorderedButtonStyle: PrimitiveButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { PressableButton(style: FilledLook(isProminent: false), configuration: configuration) }
}
public struct BorderedProminentButtonStyle: PrimitiveButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { PressableButton(style: FilledLook(isProminent: true), configuration: configuration) }
}
extension PrimitiveButtonStyle where Self == PlainButtonStyle { public static var plain: Self { .init() } }
extension PrimitiveButtonStyle where Self == BorderlessButtonStyle {
    public static var automatic: Self { .init() }
    public static var borderless: Self { .init() }
}
extension PrimitiveButtonStyle where Self == BorderedButtonStyle { public static var bordered: Self { .init() } }
extension PrimitiveButtonStyle where Self == BorderedProminentButtonStyle { public static var borderedProminent: Self { .init() } }

struct AnyButtonStyle {
    let make: @MainActor (PrimitiveButtonStyleConfiguration) -> AnyView
    /// Whether it is the grey `.bordered` style.
    var isBordered = false
    var fillsRow = false
    nonisolated init<S: PrimitiveButtonStyle>(_ style: S, in outer: AnyButtonStyle? = nil) { make = { AnyView(TriggerStyleBody(box: StyleBox(style: style), outer: outer, configuration: $0)) }; isBordered = style is BorderedButtonStyle; fillsRow = style is PlainRowButtonStyle }
    nonisolated init<S: ButtonStyle>(_ style: S, in outer: AnyButtonStyle? = nil) { self.init(PressStyleAdapter(style: style), in: outer) }
}
private struct ButtonStyleKey: EnvironmentKey { static var defaultValue: AnyButtonStyle? { nil } }
extension EnvironmentValues { var buttonStyle: AnyButtonStyle? { get { self[ButtonStyleKey.self] } set { self[ButtonStyleKey.self] = newValue } } }
extension View {
    nonisolated public func buttonStyle<S: ButtonStyle>(_ style: S) -> some View { changeEnvironment(\.buttonStyle, by: style) { $0 = AnyButtonStyle(style, in: $0) } }
    nonisolated public func buttonStyle<S: PrimitiveButtonStyle>(_ style: S) -> some View { changeEnvironment(\.buttonStyle, by: style) { $0 = AnyButtonStyle(style, in: $0) } }
}

private struct AlertKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isInAlert: Bool { get { self[AlertKey.self] } set { self[AlertKey.self] = newValue } } }

/// A button's action often holds all of the view around it, as in a row of a list, so it is another one whenever anything there changes.
/// What the style makes of the button only knows `newest`, and isn't worked out again for that.
private struct StyledButton: View {
    final class Newest { var action: () -> Void = {} }
    let style: AnyButtonStyle, configuration: PrimitiveButtonStyleConfiguration
    @State private var newest = Newest()
    var body: some View {
        newest.action = configuration.action
        return style.make(.init(role: configuration.role, label: configuration.label, action: { [newest] in newest.action() }))
    }
}
public struct Button<Label: View>: View {
    let role: ButtonRole?, action: @MainActor () -> Void, label: Label
    @Environment(\.buttonStyle) private var style
    @Environment(\.isInAlert) private var isInAlert
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isInList) private var isInList
    @preconcurrency public init(role: ButtonRole? = nil, action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) { (self.role, self.action, self.label) = (role, action, label()) }
    public var body: some View {
        StyledButton(style: style ?? AnyButtonStyle(BorderlessButtonStyle(isRow: isInList)), configuration: .init(role: role, label: StyleContent(view: isInAlert && !usesGlass && role == .cancel ? AnyView(InARow(content: label.fontWeight(.semibold))) : AnyView(InARow(content: label))), action: action))
            .environment(\.buttonFillsRow, style?.fillsRow ?? true)
            .trait { $0.isButton = true; if let role { $0.buttonRole = role } }
    }
}
extension Button where Label == PrimitiveButtonStyleConfiguration.Label {
    /// For styles that change the button they get. It looks as the style around them says.
    public init(_ configuration: PrimitiveButtonStyleConfiguration) { self.init(role: configuration.role, action: configuration.action) { configuration.label } }
}
extension Button where Label == Text {
    @preconcurrency public init(_ title: LocalizedStringKey, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { Text(title) } }
    @preconcurrency @_disfavoredOverload public init<S: StringProtocol>(_ title: S, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { Text(title) } }
}
/// The words and symbols that the system has for a button's role.
public struct DefaultButtonLabel: View {
    let role: ButtonRole
    @Environment(\.isInBar) private var isInBar
    private var words: (title: LocalizedStringKey, symbol: String) {
        switch role {
        case .cancel: ("Cancel", "xmark")
        case .close: ("Close", "xmark")
        case .destructive: ("Delete", "trash")
        default: ("Done", "checkmark")
        }
    }
    public var body: some View { if isInBar { Label(words.title, systemImage: words.symbol) } else { Text(words.title) } }
}
extension Button where Label == DefaultButtonLabel {
    @preconcurrency public init(role: ButtonRole, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { DefaultButtonLabel(role: role) } }
}
extension Button where Label == SwiftUI.Label<Text, Image> {
    @preconcurrency @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage: String, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(title, systemImage: systemImage) } }
    @preconcurrency public init(_ title: LocalizedStringKey, systemImage: String, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(title, systemImage: systemImage) } }
}
public struct Link<Label: View>: View {
    let url: URL, label: Label
    @Environment(\.openURL) private var openURL
    public init(destination: URL, @ViewBuilder label: () -> Label) { (url, self.label) = (destination, label()) }
    public var body: some View { Button(action: { openURL(url) }) { label } }
}
extension Link where Label == Text {
    public init(_ title: LocalizedStringKey, destination: URL) { self.init(destination: destination) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, destination: URL) { self.init(destination: destination) { Text(title) } }
}

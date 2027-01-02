import Foundation

// The style protocols of the controls. The built-in styles only name a look that the control draws
// itself. Toggles, labels, progress views, group boxes and text fields also take custom styles.

// MARK: - Lists, pickers and date pickers

@MainActor @preconcurrency public protocol ListStyle { var _kind: _ListStyleKind { get } }
public struct DefaultListStyle: ListStyle { public init() {}; public var _kind: _ListStyleKind { .automatic } }
public struct PlainListStyle: ListStyle { public init() {}; public var _kind: _ListStyleKind { .plain } }
public struct GroupedListStyle: ListStyle { public init() {}; public var _kind: _ListStyleKind { .grouped } }
public struct InsetGroupedListStyle: ListStyle { public init() {}; public var _kind: _ListStyleKind { .insetGrouped } }
public struct InsetListStyle: ListStyle { public init() {}; public var _kind: _ListStyleKind { .plain } }
public struct SidebarListStyle: ListStyle { public init() {}; public var _kind: _ListStyleKind { .sidebar } }
extension ListStyle where Self == DefaultListStyle { public static var automatic: Self { .init() } }
extension ListStyle where Self == PlainListStyle { public static var plain: Self { .init() } }
extension ListStyle where Self == GroupedListStyle { public static var grouped: Self { .init() } }
extension ListStyle where Self == InsetGroupedListStyle { public static var insetGrouped: Self { .init() } }
extension ListStyle where Self == InsetListStyle { public static var inset: Self { .init() } }
extension ListStyle where Self == SidebarListStyle { public static var sidebar: Self { .init() } }

@MainActor @preconcurrency public protocol PickerStyle { var _kind: _PickerStyleKind { get } }
public struct DefaultPickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .automatic } }
public struct MenuPickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .menu } }
public struct SegmentedPickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .segmented } }
public struct InlinePickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .inline } }
public struct WheelPickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .wheel } }
extension PickerStyle where Self == DefaultPickerStyle { public static var automatic: Self { .init() } }
extension PickerStyle where Self == MenuPickerStyle { public static var menu: Self { .init() } }
extension PickerStyle where Self == SegmentedPickerStyle { public static var segmented: Self { .init() } }
extension PickerStyle where Self == InlinePickerStyle { public static var inline: Self { .init() } }
extension PickerStyle where Self == WheelPickerStyle { public static var wheel: Self { .init() } }
/// The choices are on a screen of their own, or in a menu in one.
public struct NavigationLinkPickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .navigationLink } }
extension PickerStyle where Self == NavigationLinkPickerStyle { public static var navigationLink: Self { .init() } }
/// In a menu, the choices are side by side. Elsewhere they are segments.
public struct PalettePickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .palette } }
/// On iOS these look like segments.
public struct TabsPickerStyle: PickerStyle { public init() {}; public var _kind: _PickerStyleKind { .segmented } }
extension PickerStyle where Self == TabsPickerStyle { public static var tabs: Self { .init() } }
extension PickerStyle where Self == PalettePickerStyle { public static var palette: Self { .init() } }

@MainActor @preconcurrency public protocol DatePickerStyle {
    associatedtype Body: View
    typealias Configuration = DatePickerStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct DatePickerStyleConfiguration {
    public typealias Label = StyleContent
    public let label: Label
    @Binding public var selection: Date
    /// The limits, if the app gave any.
    public var minimumDate: Date?, maximumDate: Date?
    public var displayedComponents: DatePickerComponents
    /// The same date picker in one of the looks of the system.
    @MainActor func picker(_ kind: _DatePickerStyleKind) -> some View {
        DatePicker(selection: $selection, in: (minimumDate ?? .distantPast) ... max(maximumDate ?? .distantFuture, minimumDate ?? .distantPast), displayedComponents: displayedComponents) { label }
            .environment(\.datePickerStyle, AnyDatePickerStyle(kind: kind))
    }
}
struct AnyDatePickerStyle {
    var kind = _DatePickerStyleKind.automatic
    var make: (@MainActor (DatePickerStyleConfiguration) -> AnyView)?
}
private struct DatePickerStyleBody<S: DatePickerStyle>: View {
    var box: StyleBox<S>
    let configuration: DatePickerStyleConfiguration
    // A date picker inside the style has the standard look.
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.datePickerStyle, AnyDatePickerStyle()) }
}
private protocol BuiltInDatePickerStyle { var kind: _DatePickerStyleKind { get } }
public struct DefaultDatePickerStyle: DatePickerStyle, BuiltInDatePickerStyle { public init() {}; var kind: _DatePickerStyleKind { .automatic }; public func makeBody(configuration: Configuration) -> some View { configuration.picker(kind) } }
public struct CompactDatePickerStyle: DatePickerStyle, BuiltInDatePickerStyle { public init() {}; var kind: _DatePickerStyleKind { .compact }; public func makeBody(configuration: Configuration) -> some View { configuration.picker(kind) } }
public struct GraphicalDatePickerStyle: DatePickerStyle, BuiltInDatePickerStyle { public init() {}; var kind: _DatePickerStyleKind { .graphical }; public func makeBody(configuration: Configuration) -> some View { configuration.picker(kind) } }
public struct WheelDatePickerStyle: DatePickerStyle, BuiltInDatePickerStyle { public init() {}; var kind: _DatePickerStyleKind { .wheel }; public func makeBody(configuration: Configuration) -> some View { configuration.picker(kind) } }
extension DatePickerStyle where Self == DefaultDatePickerStyle { public static var automatic: Self { .init() } }
extension DatePickerStyle where Self == CompactDatePickerStyle { public static var compact: Self { .init() } }
extension DatePickerStyle where Self == GraphicalDatePickerStyle { public static var graphical: Self { .init() } }
extension DatePickerStyle where Self == WheelDatePickerStyle { public static var wheel: Self { .init() } }

extension View {
    nonisolated public func listStyle<S: ListStyle>(_ style: S) -> some View { environment(\.listStyle, style._kind).environment(\.foldsSections, S.self == SidebarListStyle.self) }
    nonisolated public func pickerStyle<S: PickerStyle>(_ style: S) -> some View { environment(\.pickerStyle, style._kind) }
    nonisolated public func datePickerStyle<S: DatePickerStyle>(_ style: S) -> some View {
        changeEnvironment(\.datePickerStyle, by: style) { $0 = (style as? any BuiltInDatePickerStyle).map { AnyDatePickerStyle(kind: $0.kind) } ?? AnyDatePickerStyle { AnyView(DatePickerStyleBody(box: StyleBox(style: style), configuration: $0)) } }
    }
}

@MainActor @preconcurrency public protocol ScrollTargetBehavior {
    typealias TargetContext = ScrollTargetBehaviorContext
    typealias PropertiesContext = ScrollTargetBehaviorPropertiesContext
    typealias Properties = ScrollTargetBehaviorProperties
    /// Changes where a flick ends.
    func updateTarget(_ target: inout ScrollTarget, context: TargetContext)
    func properties(context: PropertiesContext) -> Properties
    var _kind: _ScrollTargetBehaviorKind { get }
}
extension ScrollTargetBehavior {
    public func properties(context: PropertiesContext) -> Properties { Properties() }
    public var _kind: _ScrollTargetBehaviorKind { .custom(self) }
}
public struct ScrollTarget: Hashable, Sendable {
    public var rect: CGRect, anchor: UnitPoint?
    public init(rect: CGRect, anchor: UnitPoint? = nil) { (self.rect, self.anchor) = (rect, anchor) }
    public static func == (a: Self, b: Self) -> Bool { a.rect == b.rect && a.anchor == b.anchor }
    public func hash(into hasher: inout Hasher) { for v in [rect.minX, rect.minY, rect.width, rect.height] { hasher.combine(v) }; hasher.combine(anchor) }
}
@dynamicMemberLookup public struct ScrollTargetBehaviorContext {
    /// Where the scroll view was when the finger went down.
    public let originalTarget: ScrollTarget
    public let velocity: CGVector, contentSize: CGSize, containerSize: CGSize, axes: Axis.Set
    let environment: EnvironmentValues
    public subscript<T>(dynamicMember path: KeyPath<EnvironmentValues, T>) -> T { environment[keyPath: path] }
}
@dynamicMemberLookup public struct ScrollTargetBehaviorPropertiesContext {
    public let axes: Axis.Set
    public let environment: EnvironmentValues
    public subscript<T>(dynamicMember path: KeyPath<EnvironmentValues, T>) -> T { environment[keyPath: path] }
}
/// Whether one flick goes no further than one screen. Not followed for behaviors of the app's own.
public struct ScrollTargetBehaviorProperties: Sendable { public var limitsScrolls = false; public init() {} }
public struct AnyScrollTargetBehavior: ScrollTargetBehavior {
    public let base: any ScrollTargetBehavior
    public init<B: ScrollTargetBehavior>(_ base: B) { self.base = base }
    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) { base.updateTarget(&target, context: context) }
    public var _kind: _ScrollTargetBehaviorKind { base._kind }
}
public struct PagingScrollTargetBehavior: ScrollTargetBehavior {
    public init() {}
    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        func snap(_ value: CGFloat, _ start: CGFloat, _ page: CGFloat) -> CGFloat { page > 0 ? min(max((value / page).rounded(), (start / page).rounded() - 1), (start / page).rounded() + 1) * page : value }
        let start = context.originalTarget.rect
        if context.axes.contains(.horizontal) { target.rect.origin.x = snap(target.rect.minX, start.minX, context.containerSize.width) }
        if context.axes.contains(.vertical) { target.rect.origin.y = snap(target.rect.minY, start.minY, context.containerSize.height) }
    }
    public var _kind: _ScrollTargetBehaviorKind { .paging }
}
public struct ViewAlignedScrollTargetBehavior: ScrollTargetBehavior {
    public struct LimitBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), always = Self(name: "always"), alwaysByOne = Self(name: "alwaysByOne"), alwaysByFew = Self(name: "alwaysByFew"), never = Self(name: "never") }
    let limit: LimitBehavior, anchor: UnitPoint?
    public init(limitBehavior: LimitBehavior = .automatic) { (limit, anchor) = (limitBehavior, nil) }
    /// Which part of a view lines up with the same part of the scroll view. Without one it is the start.
    public init(anchor: UnitPoint?) { (limit, self.anchor) = (.automatic, anchor) }
    public init(limitBehavior: LimitBehavior, anchor: UnitPoint?) { (limit, self.anchor) = (limitBehavior, anchor) }
    /// The scroll view aligns the views itself, so called from another behavior this changes nothing.
    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {}
    public var _kind: _ScrollTargetBehaviorKind { limit == .never ? .viewAlignedUnlimited(anchor) : .viewAligned(anchor) }
}
extension ScrollTargetBehavior where Self == PagingScrollTargetBehavior { public static var paging: Self { .init() } }
extension ScrollTargetBehavior where Self == ViewAlignedScrollTargetBehavior {
    public static var viewAligned: Self { .init() }
    public static func viewAligned(limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior) -> Self { .init(limitBehavior: limitBehavior) }
    public static func viewAligned(anchor: UnitPoint?) -> Self { .init(anchor: anchor) }
    public static func viewAligned(limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior, anchor: UnitPoint?) -> Self { .init(limitBehavior: limitBehavior, anchor: anchor) }
}
extension View { nonisolated public func scrollTargetBehavior<B: ScrollTargetBehavior>(_ behavior: B) -> some View { environment(\.scrollBehavior, behavior._kind) } }

// MARK: - Toggles

public struct ToggleStyleConfiguration {
    public typealias Label = StyleContent
    public let label: Label
    @Binding public var isOn: Bool
    /// It stands for several values that differ.
    public var isMixed = false
}
@MainActor @preconcurrency public protocol ToggleStyle {
    associatedtype Body: View
    typealias Configuration = ToggleStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct SwitchToggleStyle: ToggleStyle {
    let tint: Color?
    public init() { tint = nil }
    public init(tint: Color) { self.tint = tint }
    @ViewBuilder public func makeBody(configuration: Configuration) -> some View {
        if let tint { SwitchToggle(configuration: configuration).tint(tint) } else { SwitchToggle(configuration: configuration) }
    }
}
public struct ButtonToggleStyle: ToggleStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { ToggleButton(configuration: configuration) }
}
private struct ToggleButton: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.controlSize) private var size
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.buttonBorderShape) private var border
    var body: some View {
        let isOn = configuration.isOn, shape = border.kind == .automatic && (usesGlass || size.isSmall) ? .capsule : border
        Button { configuration.isOn.toggle() } label: {
            configuration.label.centersLines().buttonFont(size).foregroundStyle(.tint)
                .padding(size.buttonPadding)
                .background(isOn ? AnyShapeStyle(_OpacityShapeStyle(base: TintShapeStyle(), value: 0.18)) : AnyShapeStyle(Color.clear), in: shape)
        }
        .buttonStyle(.plainRow)
        .accessibilityValue(Text(verbatim: isOn ? "1" : "0"))
    }
}
public struct DefaultToggleStyle: ToggleStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { SwitchToggle(configuration: configuration) }
}
extension ToggleStyle where Self == DefaultToggleStyle { public static var automatic: Self { .init() } }
extension ToggleStyle where Self == SwitchToggleStyle { public static var `switch`: Self { .init() } }
extension ToggleStyle where Self == ButtonToggleStyle { public static var button: Self { .init() } }
private struct ToggleStyleBody<S: ToggleStyle>: View {
    var box: StyleBox<S>
    let outer: AnyToggleStyle?
    let configuration: ToggleStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.toggleStyle, outer) }
}
struct AnyToggleStyle { let make: @MainActor (ToggleStyleConfiguration) -> AnyView }
private struct ToggleStyleKey: EnvironmentKey { static var defaultValue: AnyToggleStyle? { nil } }
extension EnvironmentValues { var toggleStyle: AnyToggleStyle? { get { self[ToggleStyleKey.self] } set { self[ToggleStyleKey.self] = newValue } } }
extension View {
    nonisolated public func toggleStyle<S: ToggleStyle>(_ style: S) -> some View {
        changeEnvironment(\.toggleStyle, by: style) { value in
            let outer = value
            value = AnyToggleStyle { AnyView(ToggleStyleBody(box: StyleBox(style: style), outer: outer, configuration: $0)) }
        }
    }
}

// MARK: - Labels

public struct LabelStyleConfiguration {
    public typealias Title = StyleContent
    public typealias Icon = StyleContent
    public let title: Title, icon: Icon
}
@MainActor @preconcurrency public protocol LabelStyle {
    associatedtype Body: View
    typealias Configuration = LabelStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
/// A built-in style. The label itself draws it, because its look depends on where the label is.
protocol BuiltInLabelStyle { var kind: LabelLayout { get } }
enum LabelLayout { case both, iconOnly, titleOnly }
public struct DefaultLabelStyle: LabelStyle, BuiltInLabelStyle {
    public init() {}
    var kind: LabelLayout { .both }
    public func makeBody(configuration: Configuration) -> some View { Label { configuration.title } icon: { configuration.icon }.builtIn(kind) }
}
public struct TitleAndIconLabelStyle: LabelStyle, BuiltInLabelStyle {
    public init() {}
    var kind: LabelLayout { .both }
    public func makeBody(configuration: Configuration) -> some View { Label { configuration.title } icon: { configuration.icon }.builtIn(kind) }
}
public struct IconOnlyLabelStyle: LabelStyle, BuiltInLabelStyle {
    public init() {}
    var kind: LabelLayout { .iconOnly }
    public func makeBody(configuration: Configuration) -> some View { configuration.icon }
}
public struct TitleOnlyLabelStyle: LabelStyle, BuiltInLabelStyle {
    public init() {}
    var kind: LabelLayout { .titleOnly }
    public func makeBody(configuration: Configuration) -> some View { configuration.title }
}
extension LabelStyle where Self == DefaultLabelStyle { public static var automatic: Self { .init() } }
extension LabelStyle where Self == TitleAndIconLabelStyle { public static var titleAndIcon: Self { .init() } }
extension LabelStyle where Self == IconOnlyLabelStyle { public static var iconOnly: Self { .init() } }
extension LabelStyle where Self == TitleOnlyLabelStyle { public static var titleOnly: Self { .init() } }
private struct LabelStyleBody<S: LabelStyle>: View {
    var box: StyleBox<S>
    let configuration: LabelStyleConfiguration
    // A style may wrap the label it was given, so the inside starts again from the default look.
    var body: some View { box.style.makeBody(configuration: configuration).builtIn(.both) }
}
struct AnyLabelStyle {
    var kind = LabelLayout.both
    var make: (@MainActor (LabelStyleConfiguration) -> AnyView)?
}
private struct LabelStyleKey: EnvironmentKey { static var defaultValue: AnyLabelStyle { AnyLabelStyle() } }
extension EnvironmentValues { var labelStyle: AnyLabelStyle { get { self[LabelStyleKey.self] } set { self[LabelStyleKey.self] = newValue } } }
extension View {
    func builtIn(_ kind: LabelLayout) -> some View { environment(\.labelStyle, AnyLabelStyle(kind: kind)) }
    nonisolated public func labelStyle<S: LabelStyle>(_ style: S) -> some View {
        changeEnvironment(\.labelStyle, by: style) { $0 = (style as? any BuiltInLabelStyle).map { AnyLabelStyle(kind: $0.kind) } ?? AnyLabelStyle { AnyView(LabelStyleBody(box: StyleBox(style: style), configuration: $0)) } }
    }
}
extension Label where Title == LabelStyleConfiguration.Title, Icon == LabelStyleConfiguration.Icon {
    public init(_ configuration: LabelStyleConfiguration) { self.init { configuration.title } icon: { configuration.icon } }
}

// MARK: - Progress views

public struct ProgressViewStyleConfiguration {
    public typealias Label = StyleContent
    public typealias CurrentValueLabel = StyleContent
    public let fractionCompleted: Double?
    public var label: Label?, currentValueLabel: CurrentValueLabel?
}
@MainActor @preconcurrency public protocol ProgressViewStyle {
    associatedtype Body: View
    typealias Configuration = ProgressViewStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct DefaultProgressViewStyle: ProgressViewStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { ProgressBody(configuration: configuration, isCircular: configuration.fractionCompleted == nil) }
}
public struct LinearProgressViewStyle: ProgressViewStyle {
    let tint: Color?
    public init() { tint = nil }
    public init(tint: Color) { self.tint = tint }
    @ViewBuilder public func makeBody(configuration: Configuration) -> some View {
        if let tint { ProgressBody(configuration: configuration, isCircular: false).tint(tint) } else { ProgressBody(configuration: configuration, isCircular: false) }
    }
}
public struct CircularProgressViewStyle: ProgressViewStyle {
    let tint: Color?
    public init() { tint = nil }
    public init(tint: Color) { self.tint = tint }
    @ViewBuilder public func makeBody(configuration: Configuration) -> some View {
        if let tint { ProgressBody(configuration: configuration, isCircular: true).tint(tint) } else { ProgressBody(configuration: configuration, isCircular: true) }
    }
}
extension ProgressViewStyle where Self == DefaultProgressViewStyle { public static var automatic: Self { .init() } }
extension ProgressViewStyle where Self == LinearProgressViewStyle { public static var linear: Self { .init() } }
extension ProgressViewStyle where Self == CircularProgressViewStyle { public static var circular: Self { .init() } }
private struct ProgressStyleBody<S: ProgressViewStyle>: View {
    var box: StyleBox<S>
    let configuration: ProgressViewStyleConfiguration
    // A progress view inside has the standard look, or the style would go on inside itself.
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.progressViewStyle, nil) }
}
struct AnyProgressViewStyle { let make: @MainActor (ProgressViewStyleConfiguration) -> AnyView }
private struct ProgressStyleKey: EnvironmentKey { static var defaultValue: AnyProgressViewStyle? { nil } }
extension EnvironmentValues { var progressViewStyle: AnyProgressViewStyle? { get { self[ProgressStyleKey.self] } set { self[ProgressStyleKey.self] = newValue } } }
extension View {
    nonisolated public func progressViewStyle<S: ProgressViewStyle>(_ style: S) -> some View { changeEnvironment(\.progressViewStyle, by: style) { $0 = AnyProgressViewStyle { AnyView(ProgressStyleBody(box: StyleBox(style: style), configuration: $0)) } } }
}

// MARK: - Text fields

@MainActor @preconcurrency public protocol TextFieldStyle {
    associatedtype _Body: View
    typealias _Label = StyleContent
    @ViewBuilder func _body(configuration: TextField<Self._Label>) -> _Body
}
protocol BuiltInTextFieldStyle { var kind: _TextFieldStyleKind { get } }
public struct DefaultTextFieldStyle: TextFieldStyle, BuiltInTextFieldStyle {
    public init() {}
    var kind: _TextFieldStyleKind { .automatic }
    public func _body(configuration: TextField<_Label>) -> some View { configuration.environment(\.textFieldStyle, .init(kind: kind)) }
}
public struct PlainTextFieldStyle: TextFieldStyle, BuiltInTextFieldStyle {
    public init() {}
    var kind: _TextFieldStyleKind { .plain }
    public func _body(configuration: TextField<_Label>) -> some View { configuration.environment(\.textFieldStyle, .init(kind: kind)) }
}
public struct RoundedBorderTextFieldStyle: TextFieldStyle, BuiltInTextFieldStyle {
    public init() {}
    var kind: _TextFieldStyleKind { .roundedBorder }
    public func _body(configuration: TextField<_Label>) -> some View { configuration.environment(\.textFieldStyle, .init(kind: kind)) }
}
/// The rounded border. `textInputBorderShape` doesn't change it on an iPhone, as measured on iOS 27.2.
public struct BorderedTextFieldStyle: TextFieldStyle, BuiltInTextFieldStyle {
    public init() {}
    var kind: _TextFieldStyleKind { .bordered }
    public func _body(configuration: TextField<_Label>) -> some View { configuration.environment(\.textFieldStyle, .init(kind: kind)) }
}
public struct TextInputBorderShape: Hashable, Sendable {
    let name: String
    public static var automatic: Self { Self(name: "automatic") }
    public static var capsule: Self { Self(name: "capsule") }
    public static var roundedRectangle: Self { Self(name: "roundedRectangle") }
}
/// The shape of the border that text fields have, for an app's own background of one.
public struct _TextInputBorder: Shape {
    nonisolated public func path(in rect: CGRect) -> Path { Path(roundedRect: rect, cornerRadius: 5, style: .continuous) }
}
extension Shape where Self == _TextInputBorder { public static var textInputBorder: Self { .init() } }
extension View {
    /// Has no effect on an iPhone.
    nonisolated public func textInputBorderShape(_ shape: TextInputBorderShape) -> some View { self }
}
extension TextFieldStyle where Self == BorderedTextFieldStyle { public static var bordered: Self { .init() } }
extension TextFieldStyle where Self == DefaultTextFieldStyle { public static var automatic: Self { .init() } }
extension TextFieldStyle where Self == PlainTextFieldStyle { public static var plain: Self { .init() } }
extension TextFieldStyle where Self == RoundedBorderTextFieldStyle { public static var roundedBorder: Self { .init() } }
private struct TextFieldStyleBody<S: TextFieldStyle>: View {
    var box: StyleBox<S>
    let field: TextField<StyleContent>
    var body: some View { box.style._body(configuration: field).environment(\.textFieldStyle, AnyTextFieldStyle()) }
}
struct AnyTextFieldStyle {
    var kind = _TextFieldStyleKind.automatic
    var make: (@MainActor (TextField<StyleContent>) -> AnyView)?
}
private struct FieldStyleKey: EnvironmentKey { static var defaultValue: AnyTextFieldStyle { AnyTextFieldStyle() } }
extension EnvironmentValues { var textFieldStyle: AnyTextFieldStyle { get { self[FieldStyleKey.self] } set { self[FieldStyleKey.self] = newValue } } }
extension View {
    nonisolated public func textFieldStyle<S: TextFieldStyle>(_ style: S) -> some View {
        changeEnvironment(\.textFieldStyle, by: style) { $0 = (style as? any BuiltInTextFieldStyle).map { AnyTextFieldStyle(kind: $0.kind) } ?? AnyTextFieldStyle { AnyView(TextFieldStyleBody(box: StyleBox(style: style), field: $0)) } }
    }
}

// MARK: - Group boxes

public struct GroupBoxStyleConfiguration {
    public typealias Label = StyleContent
    public typealias Content = StyleContent
    public let label: Label, content: Content
    var hasLabel = true
}
@MainActor @preconcurrency public protocol GroupBoxStyle {
    associatedtype Body: View
    typealias Configuration = GroupBoxStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct DefaultGroupBoxStyle: GroupBoxStyle {
    @Environment(\.boxLevel) private var level
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.label.font(.headline)
            // Without a title the box is only as wide as what is in it.
            configuration.content.environment(\.boxLevel, level + 1).frame(maxWidth: configuration.hasLabel ? .infinity : nil)
        }
        .padding(16)
        .modifier(BoxBackground())
    }
}
/// How many boxes are around a view. They take turns in being gray and white.
private struct BoxLevelKey: EnvironmentKey { static var defaultValue: Int { 0 } }
extension EnvironmentValues { fileprivate var boxLevel: Int { get { self[BoxLevelKey.self] } set { self[BoxLevelKey.self] = newValue } } }
private struct BoxBackground: ViewModifier {
    @Environment(\.boxLevel) private var level
    @Environment(\.backgroundStyle) private var style
    func body(content: Content) -> some View { content.background(style ?? AnyShapeStyle(level % 2 == 0 ? Color.adaptive(0xF2F2F7, 0x1C1C1E) : .adaptive(0xFFFFFF, 0x2C2C2E)), in: RoundedRectangle(cornerRadius: 8, style: .continuous)) }
}
extension GroupBoxStyle where Self == DefaultGroupBoxStyle { public static var automatic: Self { .init() } }
private struct GroupBoxStyleBody<S: GroupBoxStyle>: View {
    var box: StyleBox<S>
    let configuration: GroupBoxStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration) }
}
struct AnyGroupBoxStyle { let make: @MainActor (GroupBoxStyleConfiguration) -> AnyView }
private struct GroupBoxStyleKey: EnvironmentKey { static var defaultValue: AnyGroupBoxStyle? { nil } }
extension EnvironmentValues { var groupBoxStyle: AnyGroupBoxStyle? { get { self[GroupBoxStyleKey.self] } set { self[GroupBoxStyleKey.self] = newValue } } }
extension View {
    nonisolated public func groupBoxStyle<S: GroupBoxStyle>(_ style: S) -> some View { changeEnvironment(\.groupBoxStyle, by: style) { $0 = AnyGroupBoxStyle { AnyView(GroupBoxStyleBody(box: StyleBox(style: style), configuration: $0).environment(\.groupBoxStyle, nil)) } } }
}
public struct GroupBox<Label: View, Content: View>: View {
    let label: Label, content: Content
    @Environment(\.groupBoxStyle) private var style
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label) = (content(), label()) }
    public init(label: Label, @ViewBuilder content: () -> Content) { (self.content, self.label) = (content(), label) }
    public var body: some View {
        let configuration = GroupBoxStyleConfiguration(label: StyleContent(view: AnyView(label)), content: StyleContent(view: AnyView(content)), hasLabel: Label.self != EmptyView.self)
        style?.make(configuration) ?? AnyView(DefaultGroupBoxStyle().makeBody(configuration: configuration))
    }
}
extension GroupBox where Label == EmptyView { public init(@ViewBuilder content: () -> Content) { self.init(content: content) { EmptyView() } } }
extension GroupBox where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
}

// MARK: - Tab views

@MainActor @preconcurrency public protocol TabViewStyle { var _page: PageTabViewStyle.IndexDisplayMode? { get } }
public struct DefaultTabViewStyle: TabViewStyle { public init() {}; public var _page: PageTabViewStyle.IndexDisplayMode? { nil } }
public struct TabBarOnlyTabViewStyle: TabViewStyle { public init() {}; public var _page: PageTabViewStyle.IndexDisplayMode? { nil } }
public struct SidebarAdaptableTabViewStyle: TabViewStyle { public init() {}; public var _page: PageTabViewStyle.IndexDisplayMode? { nil } }
/// Pages that a swipe moves between, with dots below.
public struct PageTabViewStyle: TabViewStyle {
    public struct IndexDisplayMode: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), always = Self(name: "always"), never = Self(name: "never") }
    let mode: IndexDisplayMode
    public init(indexDisplayMode: IndexDisplayMode = .automatic) { mode = indexDisplayMode }
    public var _page: IndexDisplayMode? { mode }
}
extension TabViewStyle where Self == DefaultTabViewStyle { public static var automatic: Self { .init() } }
extension TabViewStyle where Self == TabBarOnlyTabViewStyle { public static var tabBarOnly: Self { .init() } }
extension TabViewStyle where Self == SidebarAdaptableTabViewStyle { public static var sidebarAdaptable: Self { .init() } }
extension TabViewStyle where Self == PageTabViewStyle {
    public static var page: Self { .init() }
    public static func page(indexDisplayMode: PageTabViewStyle.IndexDisplayMode) -> Self { .init(indexDisplayMode: indexDisplayMode) }
}
@MainActor @preconcurrency public protocol IndexViewStyle { var _background: PageIndexViewStyle.BackgroundDisplayMode { get } }
public struct PageIndexViewStyle: IndexViewStyle {
    public struct BackgroundDisplayMode: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), interactive = Self(name: "interactive"), always = Self(name: "always"), never = Self(name: "never") }
    let mode: BackgroundDisplayMode
    public init(backgroundDisplayMode: BackgroundDisplayMode = .automatic) { mode = backgroundDisplayMode }
    public var _background: BackgroundDisplayMode { mode }
}
extension IndexViewStyle where Self == PageIndexViewStyle {
    public static var page: Self { .init() }
    public static func page(backgroundDisplayMode: PageIndexViewStyle.BackgroundDisplayMode) -> Self { .init(backgroundDisplayMode: backgroundDisplayMode) }
}
private struct TabPageKey: EnvironmentKey { static var defaultValue: PageTabViewStyle.IndexDisplayMode? { nil } }
private struct IndexBackgroundKey: EnvironmentKey { static var defaultValue: PageIndexViewStyle.BackgroundDisplayMode { .automatic } }
extension EnvironmentValues {
    var tabPages: PageTabViewStyle.IndexDisplayMode? { get { self[TabPageKey.self] } set { self[TabPageKey.self] = newValue } }
    var indexBackground: PageIndexViewStyle.BackgroundDisplayMode { get { self[IndexBackgroundKey.self] } set { self[IndexBackgroundKey.self] = newValue } }
}
extension View {
    nonisolated public func tabViewStyle<S: TabViewStyle>(_ style: S) -> some View { environment(\.tabPages, style._page).transformEnvironment(\.tabPlacement) { $0.isAdaptable = S.self == SidebarAdaptableTabViewStyle.self } }
    nonisolated public func indexViewStyle<S: IndexViewStyle>(_ style: S) -> some View { environment(\.indexBackground, style._background) }
}
/// The pages of a paged tab view, side by side.
struct PagedTabs: View {
    let children: [ChildView], index: Binding<Int>, dots: PageTabViewStyle.IndexDisplayMode
    @Environment(\.indexBackground) private var background
    @Environment(\.uikitLooks) private var looks
    var body: some View {
        let current = index.wrappedValue
        GeometryReader { proxy in
            ScrollContainer(behavior: .paging, page: index, axes: .horizontal, content: HStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.element.id) {
                    // Each page appears when it comes into view.
                    $1.frame(width: proxy.size.width, height: proxy.size.height).modifyItems { LazyCellItem($0, id: $1, env: $2, source: nil, margin: 0) }
                }
            }.environment(\.tabPages, nil))
        }
        .overlay(alignment: .bottom) {
            if dots == .always || dots == .automatic && children.count > 1 {
                HStack(spacing: background == .always ? 9.7 : 9) { ForEach(0..<children.count, id: \.self) { Circle().fill($0 == current ? looks.currentPageDot ?? .white : looks.pageDot ?? (background == .always ? Color(white: 0.67) : .white.opacity(0.3))).frame(width: 8, height: 8) } }
                    .padding(.horizontal, background == .always ? 14.5 : 12).frame(height: 26)
                    .background(background == .always ? AnyShapeStyle(Material.regular) : AnyShapeStyle(Color.clear), in: Capsule())
                    .padding(.bottom, 12)
                    .accessible { $0.element = .ignoreChildren; $0.role = "pageIndicator"; $0.value = "page \(current + 1) of \(children.count)" }
            }
        }
    }
}

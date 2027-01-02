import Foundation

public struct Form<Content: View>: View {
    let content: Content
    @Environment(\.formStyle) private var style
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View {
        if let style { style.make(FormStyleConfiguration(content: StyleContent(view: AnyView(content)))) } else { List { content } }
    }
}
public struct FormStyleConfiguration {
    public typealias Content = StyleContent
    public let content: Content
}
extension Form where Content == FormStyleConfiguration.Content { public init(_ configuration: FormStyleConfiguration) { content = configuration.content } }
@MainActor @preconcurrency public protocol FormStyle {
    associatedtype Body: View
    typealias Configuration = FormStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct AutomaticFormStyle: FormStyle { nonisolated public init() {}; public func makeBody(configuration: Configuration) -> some View { List { configuration.content } } }
public struct GroupedFormStyle: FormStyle { nonisolated public init() {}; public func makeBody(configuration: Configuration) -> some View { List { configuration.content }.listStyle(.insetGrouped) } }
/// Doesn't scroll. The titles are not lined up in a column of their own.
public struct ColumnsFormStyle: FormStyle { nonisolated public init() {}; public func makeBody(configuration: Configuration) -> some View { VStack(alignment: .leading) { configuration.content } } }
extension FormStyle where Self == AutomaticFormStyle { public static var automatic: Self { .init() } }
extension FormStyle where Self == GroupedFormStyle { public static var grouped: Self { .init() } }
extension FormStyle where Self == ColumnsFormStyle { public static var columns: Self { .init() } }
private struct FormStyleBody<S: FormStyle>: View {
    var box: StyleBox<S>
    let configuration: FormStyleConfiguration, outer: AnyFormStyle?
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.formStyle, outer) }
}
struct AnyFormStyle { let make: @MainActor (FormStyleConfiguration) -> AnyView }
private struct FormStyleKey: EnvironmentKey { static var defaultValue: AnyFormStyle? { nil } }
extension EnvironmentValues { var formStyle: AnyFormStyle? { get { self[FormStyleKey.self] } set { self[FormStyleKey.self] = newValue } } }
extension View {
    nonisolated public func formStyle<S: FormStyle>(_ style: S) -> some View {
        // These two are what a form is anyway.
        let isPlain = style is AutomaticFormStyle || style is GroupedFormStyle
        nonisolated(unsafe) let style = style
        return changeEnvironment(\.formStyle, by: style) { value in
            let outer = value
            value = isPlain ? nil : AnyFormStyle { AnyView(FormStyleBody(box: StyleBox(style: style), configuration: $0, outer: outer)) }
        }
    }
}

// MARK: - Ending a search

/// Clears the search field of this screen and ends its search.
@MainActor @preconcurrency public struct DismissSearchAction {
    let title: TitleCollapse?
    public func callAsFunction() {
        guard let title, title.isSearching.current else { return }
        title.search?.text.wrappedValue = ""
        title.isSearching.set(false, transaction: .current)
        title.search?.isPresented?.wrappedValue = false
    }
}
extension EnvironmentValues {
    /// Whether someone is using the search field of this screen.
    @MainActor public var isSearching: Bool { titleCollapse?.isSearching.get() ?? false }
    @MainActor public var dismissSearch: DismissSearchAction { DismissSearchAction(title: titleCollapse) }
}
public struct SearchPresentationToolbarBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), avoidHidingContent = Self(name: "avoidHidingContent") }

// MARK: - Sizes of sheets, which fill an iPhone anyway

public protocol PresentationSizing { func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize }
public struct PresentationSizingRoot { public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() } }
public struct PresentationSizingContext {}
extension PresentationSizing {
    public func fitted(horizontal: Bool, vertical: Bool) -> some PresentationSizing { self }
    public func sticky(horizontal: Bool = false, vertical: Bool = false) -> some PresentationSizing { self }
    public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize { .unspecified }
}
public struct AutomaticPresentationSizing: PresentationSizing, Sendable { public init() {} }
public struct PagePresentationSizing: PresentationSizing, Sendable { public init() {} }
public struct FormPresentationSizing: PresentationSizing, Sendable { public init() {} }
public struct FittedPresentationSizing: PresentationSizing, Sendable { public init() {} }
extension PresentationSizing where Self == AutomaticPresentationSizing { public static var automatic: Self { .init() } }
extension PresentationSizing where Self == PagePresentationSizing { public static var page: Self { .init() } }
extension PresentationSizing where Self == FormPresentationSizing { public static var form: Self { .init() } }
extension PresentationSizing where Self == FittedPresentationSizing { public static var fitted: Self { .init() } }

// MARK: - Settings that change nothing here

public struct MenuActionDismissBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), enabled = Self(name: "enabled"), disabled = Self(name: "disabled") }
public struct ButtonRepeatBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), enabled = Self(name: "enabled"), disabled = Self(name: "disabled") }
public struct PaletteSelectionEffect: Hashable, Sendable {
    enum Kind: Hashable, Sendable { case automatic, custom, variant(SymbolVariants) }
    let kind: Kind
    public static let automatic = Self(kind: .automatic), custom = Self(kind: .custom)
    public static func symbolVariant(_ variant: SymbolVariants) -> Self { Self(kind: .variant(variant)) }
}
private struct PaletteEffectKey: EnvironmentKey { static var defaultValue: PaletteSelectionEffect { .automatic } }
extension EnvironmentValues { var paletteEffect: PaletteSelectionEffect { get { self[PaletteEffectKey.self] } set { self[PaletteEffectKey.self] = newValue } } }
public struct DialogSeverity: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), critical = Self(name: "critical"), standard = Self(name: "standard") }
extension View {
    nonisolated public func searchPresentationToolbarBehavior(_ behavior: SearchPresentationToolbarBehavior) -> some View { environment(\.searchKeepsBar, behavior == .avoidHidingContent) }
    /// With `disabled`, the menu stays open after a choice.
    nonisolated public func menuActionDismissBehavior(_ behavior: MenuActionDismissBehavior) -> some View { trait { $0.menu.staysOpen = behavior == .disabled } }
    /// Holding a button down doesn't repeat its action.
    nonisolated public func buttonRepeatBehavior(_ behavior: ButtonRepeatBehavior) -> some View { environment(\.buttonRepeatBehavior, behavior) }
    nonisolated public func labelsVisibility(_ visibility: Visibility) -> some View { transformEnvironment(\.labelsAreHidden) { if visibility != .automatic { $0 = visibility == .hidden } } }
    /// With `true`, return keys inside don't reach the `onSubmit` outside.
    nonisolated public func submitScope(_ isBlocking: Bool = true) -> some View { transformEnvironment(\.submit) { if isBlocking { $0 = nil } } }
    nonisolated public func paletteSelectionEffect(_ effect: PaletteSelectionEffect) -> some View { environment(\.paletteEffect, effect) }
    nonisolated public func dialogSeverity(_ severity: DialogSeverity) -> some View { self }
    nonisolated public func typeSelectEquivalent(_ text: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload nonisolated public func typeSelectEquivalent<S: StringProtocol>(_ text: S) -> some View { self }
    nonisolated public func defaultHoverEffect(_ effect: HoverEffect?) -> some View { self }
}
extension Alignment {
    public static let centerLastTextBaseline = Self(horizontal: .center, vertical: .lastTextBaseline)
    public static let leadingLastTextBaseline = Self(horizontal: .leading, vertical: .lastTextBaseline), trailingLastTextBaseline = Self(horizontal: .trailing, vertical: .lastTextBaseline)
    public static let trailingFirstTextBaseline = Self(horizontal: .trailing, vertical: .firstTextBaseline)
}
public enum LegibilityWeight: Hashable, Sendable { case regular, bold }
/// What an iPhone in daily use answers.
extension EnvironmentValues {
    public var isSceneCaptured: Bool { get { false } set {} }
    public var isTabBarShowingSections: Bool { false }
}

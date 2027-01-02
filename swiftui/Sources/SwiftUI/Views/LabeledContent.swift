import Foundation

public struct LabeledContent<Label: View, Content: View>: View {
    nonisolated(unsafe) let label: Label, content: Content
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label) = (content(), label()) }
    @Environment(\.labeledContentStyle) private var style
    public var body: some View {
        style.make(LabeledContentStyleConfiguration(label: StyleContent(view: AnyView(label)), content: StyleContent(view: AnyView(content))))
    }
}
public struct LabeledContentStyleConfiguration {
    public typealias Label = StyleContent
    public typealias Content = StyleContent
    public let label: Label, content: Content
}
extension LabeledContent where Label == LabeledContentStyleConfiguration.Label, Content == LabeledContentStyleConfiguration.Content {
    /// Inside a style, the same with the style around it.
    nonisolated public init(_ configuration: LabeledContentStyleConfiguration) { (label, content) = (configuration.label, configuration.content) }
}
@MainActor @preconcurrency public protocol LabeledContentStyle {
    associatedtype Body: View
    typealias Configuration = LabeledContentStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct AutomaticLabeledContentStyle: LabeledContentStyle {
    nonisolated public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        LabeledRow(title: configuration.label, control: configuration.content.containerForeground(Color.secondary), stacksLargeText: true).accessible { $0.element = .combineChildren; $0.role = "staticText" }
    }
}
extension LabeledContentStyle where Self == AutomaticLabeledContentStyle { public static var automatic: Self { .init() } }
private struct LabeledContentStyleBody<S: LabeledContentStyle>: View {
    var box: StyleBox<S>
    let configuration: LabeledContentStyleConfiguration, outer: AnyLabeledContentStyle
    // Labeled content in a style looks as it would without this style.
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.labeledContentStyle, outer) }
}
struct AnyLabeledContentStyle {
    let make: @MainActor (LabeledContentStyleConfiguration) -> AnyView
    static let automatic = Self { AnyView(AutomaticLabeledContentStyle().makeBody(configuration: $0)) }
}
private struct LabeledContentStyleKey: EnvironmentKey { static var defaultValue: AnyLabeledContentStyle { .automatic } }
extension EnvironmentValues { var labeledContentStyle: AnyLabeledContentStyle { get { self[LabeledContentStyleKey.self] } set { self[LabeledContentStyleKey.self] = newValue } } }
extension View {
    nonisolated public func labeledContentStyle<S: LabeledContentStyle>(_ style: S) -> some View {
        nonisolated(unsafe) let style = style
        return changeEnvironment(\.labeledContentStyle, by: style) { value in
            let outer = value
            value = AnyLabeledContentStyle { AnyView(LabeledContentStyleBody(box: StyleBox(style: style), configuration: $0, outer: outer)) }
        }
    }
}
extension LabeledContent where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
}
extension LabeledContent where Label == Text, Content == Text {
    nonisolated public init<S: StringProtocol>(_ title: LocalizedStringKey, value: S) { self.init { Text(value) } label: { Text(title) } }
    @_disfavoredOverload nonisolated public init<S1: StringProtocol, S2: StringProtocol>(_ title: S1, value: S2) { self.init { Text(value) } label: { Text(title) } }
    nonisolated public init<F: FormatStyle>(_ title: LocalizedStringKey, value: F.FormatInput, format: F) where F.FormatOutput == String { self.init { Text(value, format: format) } label: { Text(title) } }
    @_disfavoredOverload nonisolated public init<S: StringProtocol, F: FormatStyle>(_ title: S, value: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == String { self.init { Text(value, format: format) } label: { Text(title) } }
}

// MARK: - Input settings

public enum SubmitLabel: Hashable, Sendable { case done, go, send, join, route, search, `return`, next, `continue` }
public enum TextInputAutocapitalization: Hashable, Sendable { case never, words, sentences, characters }
extension View {
    nonisolated public func autocorrectionDisabled(_ disable: Bool = true) -> some View { environment(\.autocorrectionDisabled, disable) }
    nonisolated public func disableAutocorrection(_ disable: Bool?) -> some View { environment(\.disableAutocorrection, disable) }
    nonisolated public func textInputAutocapitalization(_ value: TextInputAutocapitalization?) -> some View { environment(\.autocapitalization, value ?? .sentences) }
    nonisolated public func submitLabel(_ label: SubmitLabel) -> some View { environment(\.submitLabel, label) }
    /// For `keyboardType`, which takes a UIKit type.
    @_spi(Host) nonisolated public func keyboardKind(_ kind: KeyboardKind) -> some View { environment(\.keyboardKind, kind) }
}
private struct SubmitNeedsTextKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct SubmitLabelKey: EnvironmentKey { static var defaultValue: SubmitLabel { .return } }
private struct KeyboardKindKey: EnvironmentKey { static var defaultValue: KeyboardKind { .text } }
extension EnvironmentValues {
    /// A search field's return key is off while there is no text.
    var submitNeedsText: Bool { get { self[SubmitNeedsTextKey.self] } set { self[SubmitNeedsTextKey.self] = newValue } }
    var submitLabel: SubmitLabel { get { self[SubmitLabelKey.self] } set { self[SubmitLabelKey.self] = newValue } }
    var keyboardKind: KeyboardKind { get { self[KeyboardKindKey.self] } set { self[KeyboardKindKey.self] = newValue } }
}

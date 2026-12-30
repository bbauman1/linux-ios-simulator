import Foundation

public struct LabeledContent<Label: View, Content: View>: View {
    let label: Label, content: Content
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label) = (content(), label()) }
    @Environment(\.labeledContentStyle) private var style
    public var body: some View {
        if let style { style.make(.init(label: StyleContent(view: AnyView(label)), content: StyleContent(view: AnyView(content)))) } else { DefaultLabeledRow(label: label, content: content) }
    }
}
private struct DefaultLabeledRow<Label: View, Content: View>: View {
    let label: Label, content: Content
    var body: some View {
        LabeledRow(title: label, control: content.containerForeground(Color.secondary), stacksLargeText: true).accessible { $0.element = .combineChildren; $0.role = "staticText" }
    }
}
extension LabeledContent where Label == LabeledContentStyleConfiguration.Label, Content == LabeledContentStyleConfiguration.Content {
    /// For styles that change the row they get. It looks as the style around them says.
    public init(_ configuration: LabeledContentStyleConfiguration) { self.init { configuration.content } label: { configuration.label } }
}
public struct LabeledContentStyleConfiguration {
    public typealias Label = StyleContent
    public typealias Content = StyleContent
    public let label: Label, content: Content
}
@MainActor @preconcurrency public protocol LabeledContentStyle {
    associatedtype Body: View
    typealias Configuration = LabeledContentStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct AutomaticLabeledContentStyle: LabeledContentStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { DefaultLabeledRow(label: configuration.label, content: configuration.content) }
}
extension LabeledContentStyle where Self == AutomaticLabeledContentStyle { public static var automatic: Self { .init() } }
private struct LabeledContentStyleBody<S: LabeledContentStyle>: View {
    var box: StyleBox<S>
    let outer: AnyLabeledContentStyle?
    let configuration: LabeledContentStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.labeledContentStyle, outer) }
}
struct AnyLabeledContentStyle { let make: @MainActor (LabeledContentStyleConfiguration) -> AnyView }
private struct LabeledContentStyleKey: EnvironmentKey { static var defaultValue: AnyLabeledContentStyle? { nil } }
extension EnvironmentValues { var labeledContentStyle: AnyLabeledContentStyle? { get { self[LabeledContentStyleKey.self] } set { self[LabeledContentStyleKey.self] = newValue } } }
extension View {
    nonisolated public func labeledContentStyle<S: LabeledContentStyle>(_ style: S) -> some View {
        transformEnvironment(\.labeledContentStyle) { value in
            let outer = value
            value = AnyLabeledContentStyle { AnyView(LabeledContentStyleBody(box: StyleBox(style: style), outer: outer, configuration: $0)) }
        }
    }
}
extension LabeledContent where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
}
extension LabeledContent where Label == Text, Content == Text {
    public init<S: StringProtocol>(_ title: LocalizedStringKey, value: S) { self.init { Text(value) } label: { Text(title) } }
    @_disfavoredOverload public init<S1: StringProtocol, S2: StringProtocol>(_ title: S1, value: S2) { self.init { Text(value) } label: { Text(title) } }
    public init<F: FormatStyle>(_ title: LocalizedStringKey, value: F.FormatInput, format: F) where F.FormatOutput == String { self.init { Text(value, format: format) } label: { Text(title) } }
}

// MARK: - Input settings

public enum SubmitLabel: Hashable, Sendable { case done, go, send, join, route, search, `return`, next, `continue` }
public enum TextInputAutocapitalization: Hashable, Sendable { case never, words, sentences, characters }
extension View {
    nonisolated public func autocorrectionDisabled(_ disable: Bool = true) -> some View { self }
    nonisolated public func disableAutocorrection(_ disable: Bool?) -> some View { self }
    nonisolated public func textInputAutocapitalization(_ value: TextInputAutocapitalization?) -> some View { environment(\.autocapitalization, value ?? .sentences) }
    nonisolated public func submitLabel(_ label: SubmitLabel) -> some View { environment(\.submitLabel, label) }
    /// For `keyboardType`, which takes a UIKit type.
    @_spi(Host) nonisolated public func keyboardKind(_ kind: KeyboardKind) -> some View { environment(\.keyboardKind, kind) }
}
private struct SubmitLabelKey: EnvironmentKey { static var defaultValue: SubmitLabel { .return } }
private struct KeyboardKindKey: EnvironmentKey { static var defaultValue: KeyboardKind { .text } }
extension EnvironmentValues {
    var submitLabel: SubmitLabel { get { self[SubmitLabelKey.self] } set { self[SubmitLabelKey.self] = newValue } }
    var keyboardKind: KeyboardKind { get { self[KeyboardKindKey.self] } set { self[KeyboardKindKey.self] = newValue } }
}

import Foundation

public struct LabeledContent<Label: View, Content: View>: View {
    let label: Label, content: Content
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label) = (content(), label()) }
    public var body: some View {
        LabeledRow(title: label, control: content.foregroundStyle(Color.secondary)).accessible { $0.element = .combineChildren; $0.role = "staticText" }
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

// The keyboard is outside the core, so most of these have nothing to change yet.
public enum SubmitLabel: Hashable, Sendable { case done, go, send, join, route, search, `return`, next, `continue` }
public enum TextInputAutocapitalization: Hashable, Sendable { case never, words, sentences, characters }
extension View {
    public func autocorrectionDisabled(_ disable: Bool = true) -> some View { self }
    public func textInputAutocapitalization(_ value: TextInputAutocapitalization?) -> some View { environment(\.autocapitalization, value ?? .sentences) }
    public func submitLabel(_ label: SubmitLabel) -> some View { self }
}

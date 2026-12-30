import Foundation

public struct LabeledContent<Label: View, Content: View>: View {
    let label: Label, content: Content
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label) = (content(), label()) }
    public var body: some View {
        LabeledRow(title: label, control: content.containerForeground(Color.secondary), stacksLargeText: true).accessible { $0.element = .combineChildren; $0.role = "staticText" }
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

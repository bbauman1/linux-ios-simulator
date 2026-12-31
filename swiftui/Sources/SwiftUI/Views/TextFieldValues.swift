import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#endif

/// What a field tells the view that made it.
struct FieldEvents { var editingChanged: ((Bool) -> Void)?, commit: (() -> Void)? }
private struct FieldEventsKey: EnvironmentKey { static var defaultValue: FieldEvents { FieldEvents() } }
extension EnvironmentValues { var fieldEvents: FieldEvents { get { self[FieldEventsKey.self] } set { self[FieldEventsKey.self] = newValue } } }

/// A value shown as text. What is typed becomes the value on Return or when the field loses focus. Text that can't be read is dropped.
struct FieldValue {
    let show: () -> String, read: (String) -> Void
    init<F: ParseableFormatStyle>(_ value: Binding<F.FormatInput>, _ format: F) where F.FormatOutput == String {
        show = { format.format(value.wrappedValue) }
        read = { if let new = try? format.parseStrategy.parse($0) { value.wrappedValue = new } }
    }
    init<F: ParseableFormatStyle>(_ value: Binding<F.FormatInput?>, _ format: F) where F.FormatOutput == String {
        show = { value.wrappedValue.map(format.format) ?? "" }
        read = { if $0.isEmpty { value.wrappedValue = nil } else if let new = try? format.parseStrategy.parse($0) { value.wrappedValue = new } }
    }
    init<V>(_ value: Binding<V>, _ formatter: Formatter) {
        show = { formatter.string(for: value.wrappedValue) ?? "" }
        read = { if let new = formatter._value(from: $0, as: V.self) { value.wrappedValue = new } }
    }
}
extension Formatter {
    fileprivate func _value<V>(from text: String, as type: V.Type) -> V? {
        #if canImport(FoundationAdditions) && !_runtime(_ObjC)
        if let own = self as? any _TextReading {
            let read = own._read(text)
            return (read as? NSNumber).flatMap { Self.convert($0) } ?? read as? V
        }
        #endif
        if let self = self as? NumberFormatter, let number = self.number(from: text) { return Self.convert(number) }
        if let self = self as? DateFormatter { return self.date(from: text) as? V }
        return nil
    }
    fileprivate static func convert<V>(_ number: NSNumber) -> V? {
        number as? V ?? number.doubleValue as? V ?? number.intValue as? V ?? CGFloat(number.doubleValue) as? V ?? number.decimalValue as? V ?? Float(number.doubleValue) as? V ?? (number.doubleValue as Double?) as? V
    }
}
struct ValueFieldBody: View {
    let prompt: Text, value: FieldValue, isMultiline: Bool
    @State private var typed: String?
    @Environment(\.textFieldStyle) private var style
    var body: some View {
        let text = Binding<String>(get: { [typed] in _ = typed; return self.typed ?? value.show() }, set: { self.typed = $0 })
        TextField<Text>(prompt: prompt, text: text, isMultiline: isMultiline).transformEnvironment(\.fieldEvents) { events in
            let outer = events
            events.commit = { finish(); outer.commit?() }
            events.editingChanged = { if !$0 { finish() }; outer.editingChanged?($0) }
        }
    }
    private func finish() {
        guard let new = typed else { return }
        value.read(new)
        typed = nil
    }
}

extension TextField {
    init(prompt: Text, value: FieldValue, isMultiline: Bool = false, events: FieldEvents = FieldEvents()) {
        self.init(prompt: prompt, text: .constant(""), isMultiline: isMultiline)
        (self.value, self.events) = (value, events)
    }
    init(prompt: Text, text: Binding<String>, events: FieldEvents) { self.init(prompt: prompt, text: text); self.events = events }

    public init<F: ParseableFormatStyle>(value: Binding<F.FormatInput>, format: F, prompt: Text? = nil, @ViewBuilder label: () -> Label) where F.FormatOutput == String {
        self.init(prompt: prompt ?? label() as? Text ?? Text(verbatim: ""), value: FieldValue(value, format))
    }
    public init<F: ParseableFormatStyle>(value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil, @ViewBuilder label: () -> Label) where F.FormatOutput == String {
        self.init(prompt: prompt ?? label() as? Text ?? Text(verbatim: ""), value: FieldValue(value, format))
    }
    public init<V>(value: Binding<V>, formatter: Formatter, prompt: Text? = nil, @ViewBuilder label: () -> Label) {
        self.init(prompt: prompt ?? label() as? Text ?? Text(verbatim: ""), value: FieldValue(value, formatter))
    }
}
extension TextField where Label == Text {
    public init<F: ParseableFormatStyle>(_ title: LocalizedStringKey, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(prompt: prompt ?? Text(title), value: FieldValue(value, format)) }
    public init<F: ParseableFormatStyle>(_ title: LocalizedStringKey, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(prompt: prompt ?? Text(title), value: FieldValue(value, format)) }
    @_disfavoredOverload public init<S: StringProtocol, F: ParseableFormatStyle>(_ title: S, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(prompt: prompt ?? Text(title), value: FieldValue(value, format)) }
    @_disfavoredOverload public init<S: StringProtocol, F: ParseableFormatStyle>(_ title: S, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where F.FormatOutput == String { self.init(prompt: prompt ?? Text(title), value: FieldValue(value, format)) }
    public init<V>(_ title: LocalizedStringKey, value: Binding<V>, formatter: Formatter, prompt: Text? = nil) { self.init(prompt: prompt ?? Text(title), value: FieldValue(value, formatter)) }
    @_disfavoredOverload public init<S: StringProtocol, V>(_ title: S, value: Binding<V>, formatter: Formatter, prompt: Text? = nil) { self.init(prompt: prompt ?? Text(title), value: FieldValue(value, formatter)) }

    // The older forms, with closures for the start and end of editing and for Return.
    public init(_ title: LocalizedStringKey, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void) { self.init(prompt: Text(title), text: text, events: FieldEvents(editingChanged: onEditingChanged, commit: onCommit)) }
    public init(_ title: LocalizedStringKey, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void) { self.init(prompt: Text(title), text: text, events: FieldEvents(editingChanged: onEditingChanged)) }
    public init(_ title: LocalizedStringKey, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(prompt: Text(title), text: text, events: FieldEvents(commit: onCommit)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void, onCommit: @escaping () -> Void) { self.init(prompt: Text(title), text: text, events: FieldEvents(editingChanged: onEditingChanged, commit: onCommit)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void) { self.init(prompt: Text(title), text: text, events: FieldEvents(editingChanged: onEditingChanged)) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(prompt: Text(title), text: text, events: FieldEvents(commit: onCommit)) }
    public init<V>(_ title: LocalizedStringKey, value: Binding<V>, formatter: Formatter, onEditingChanged: @escaping (Bool) -> Void = { _ in }, onCommit: @escaping () -> Void) { self.init(prompt: Text(title), value: FieldValue(value, formatter), events: FieldEvents(editingChanged: onEditingChanged, commit: onCommit)) }
    @_disfavoredOverload public init<S: StringProtocol, V>(_ title: S, value: Binding<V>, formatter: Formatter, onEditingChanged: @escaping (Bool) -> Void = { _ in }, onCommit: @escaping () -> Void) { self.init(prompt: Text(title), value: FieldValue(value, formatter), events: FieldEvents(editingChanged: onEditingChanged, commit: onCommit)) }
}
extension SecureField where Label == Text {
    public init(_ title: LocalizedStringKey, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(title, text: text); onReturn = onCommit }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, onCommit: @escaping () -> Void) { self.init(title, text: text); onReturn = onCommit }
}

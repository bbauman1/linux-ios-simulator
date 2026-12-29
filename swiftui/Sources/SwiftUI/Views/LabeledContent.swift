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

public struct DatePickerComponents: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let hourAndMinute = Self(rawValue: 1), date = Self(rawValue: 2)
}
/// Shows the date and time in the compact style. Choosing another one needs the calendar
/// popover, which is not there yet.
public struct DatePicker<Label: View>: View {
    @Binding var selection: Date
    let components: DatePickerComponents, label: Label
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.calendar) private var calendar
    public init(selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        (_selection, components, self.label) = (selection, displayedComponents, label())
    }
    public init(selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection: selection, displayedComponents: displayedComponents, label: label)
    }
    private func text(_ date: DateFormatter.Style, _ time: DateFormatter.Style) -> String {
        let formatter = DateFormatter()
        (formatter.locale, formatter.timeZone, formatter.calendar, formatter.dateStyle, formatter.timeStyle) = (locale, timeZone, calendar, date, time)
        return formatter.string(from: selection)
    }
    private func field(_ string: String) -> some View {
        Text(verbatim: string).padding(.horizontal, 11).frame(height: 34).background(Color.fill.opacity(0.6), in: RoundedRectangle(cornerRadius: 6))
            .accessible { $0.element = .combineChildren; $0.role = "button" }
    }
    public var body: some View {
        LabeledRow(title: label, control: HStack(spacing: 6) {
            if components.contains(.date) { field(text(.medium, .none)) }
            if components.contains(.hourAndMinute) { field(text(.none, .short)) }
        })
    }
}
extension DatePicker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) }
    }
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

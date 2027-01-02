#if canImport(FoundationAdditions)
import Foundation
import FoundationAdditions

extension Text { @_disfavoredOverload nonisolated public init(_ resource: LocalizedStringResource) { self.init(verbatim: String(localized: resource)) } }
extension LocalizedStringKey.StringInterpolation { public mutating func appendInterpolation(_ resource: LocalizedStringResource) { appendInterpolation(String(localized: resource)) } }
extension Label where Title == Text, Icon == Image {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, systemImage name: String) { self.init(title: { Text(title) }, icon: { Image(systemName: name) }) }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, image name: String) { self.init(title: { Text(title) }, icon: { Image(name) }) }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, image resource: ImageResource) { self.init(title: { Text(title) }, icon: { Image(resource) }) }
}
extension Button where Label == Text { @preconcurrency @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { Text(title) } } }
extension Button where Label == SwiftUI.Label<Text, Image> {
    @preconcurrency @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, systemImage: String, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(title, systemImage: systemImage) } }
}
extension Tab where Value == Never, Label == DefaultTabLabel {
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
}
extension Tab where Label == DefaultTabLabel {
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    @_disfavoredOverload nonisolated public init<T: Hashable>(_ title: LocalizedStringResource, systemImage: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(content: content, header: { Text(title) }) }
}
extension TextField where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, text: Binding<String>, prompt: Text? = nil) { self.init(String(localized: title), text: text, prompt: prompt) }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, text: Binding<String>, prompt: Text? = nil, axis: Axis) { self.init(String(localized: title), text: text, prompt: prompt, axis: axis) }
}
extension SecureField where Label == Text { @_disfavoredOverload public init(_ title: LocalizedStringResource, text: Binding<String>, prompt: Text? = nil) { self.init(String(localized: title), text: text, prompt: prompt) } }
extension Toggle where Label == Text { @_disfavoredOverload public init(_ title: LocalizedStringResource, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(title) } } }
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, systemImage: String, isOn: Binding<Bool>) { self.init(isOn: isOn) { SwiftUI.Label(title, systemImage: systemImage) } }
}
extension Picker where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { Text(title) } }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
}
extension Stepper where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(label: { Text(title) }, onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public init<V: Strideable>(_ title: LocalizedStringResource, value: Binding<V>, in bounds: ClosedRange<V>? = nil, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(String(localized: title), value: value, in: bounds, step: step, onEditingChanged: onEditingChanged) }
}
extension ProgressView where Label == Text, CurrentValueLabel == EmptyView {
    @_disfavoredOverload public init(_ title: LocalizedStringResource) { self.init { Text(title) } }
    @_disfavoredOverload public init<V: BinaryFloatingPoint>(_ title: LocalizedStringResource, value: V?, total: V = 1) { self.init(value: value, total: total) { Text(title) } }
}
extension DatePicker where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) } }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
}
extension ColorPicker where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(title) } }
}
extension DisclosureGroup where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(title) } }
}
extension Link where Label == Text { @_disfavoredOverload public init(_ title: LocalizedStringResource, destination: URL) { self.init(destination: destination) { Text(title) } } }
extension Menu where Label == Text { @_disfavoredOverload public init(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } } }
extension Menu where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, systemImage: String, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
}
extension NavigationLink where Label == Text, Destination: View {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(title) } }
}
extension NavigationLink where Label == Text, Destination == Never {
    @_disfavoredOverload public init<P: Hashable>(_ title: LocalizedStringResource, value: P?) { self.init(value: value) { Text(title) } }
}
extension GroupBox where Label == Text { @_disfavoredOverload public init(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } } }
extension LabeledContent where Label == Text, Content: View { @_disfavoredOverload public init(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } } }
extension LabeledContent where Label == Text, Content == Text { @_disfavoredOverload public init<S: StringProtocol>(_ title: LocalizedStringResource, value: S) { self.init(content: { Text(value) }) { Text(title) } } }
extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, systemImage name: String, description: Text? = nil) { self.init(Text(title), Image(systemName: name), description) }
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, image name: String, description: Text? = nil) { self.init(Text(title), Image(name), description) }
}
extension View {
    @_disfavoredOverload nonisolated public func navigationTitle(_ title: LocalizedStringResource) -> some View { navigationTitle(Text(title)) }
    @_disfavoredOverload nonisolated public func navigationSubtitle(_ subtitle: LocalizedStringResource) -> some View { navigationSubtitle(Text(subtitle)) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { alert(Text(title), isPresented: isPresented, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func alert<A: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { alert(Text(title), isPresented: isPresented, actions: actions) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func alert<A: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions) }
    @_disfavoredOverload nonisolated public func accessibilityHint(_ hint: LocalizedStringResource) -> some View { accessibilityHint(Text(hint)) }
    @_disfavoredOverload nonisolated public func accessibilityValue(_ value: LocalizedStringResource) -> some View { accessibilityValue(Text(value)) }
    @_disfavoredOverload nonisolated public func accessibilityHint(_ hint: LocalizedStringResource, isEnabled: Bool) -> some View { accessibilityHint(Text(hint), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityValue(_ value: LocalizedStringResource, isEnabled: Bool) -> some View { accessibilityValue(Text(value), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: LocalizedStringResource, isEnabled: Bool) -> some View { accessibilityLabel(Text(label), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityAction(named name: LocalizedStringResource, _ handler: @escaping () -> Void) -> some View { accessibilityAction(named: Text(name), handler) }
    @_disfavoredOverload nonisolated public func help(_ text: LocalizedStringResource) -> some View { help(Text(text)) }
    @_disfavoredOverload nonisolated public func badge(_ label: LocalizedStringResource?) -> some View { badge(label.map { Text($0) }) }
    @_disfavoredOverload nonisolated public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringResource) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: LocalizedStringResource) -> some View { accessibilityLabel(Text(label)) }
}
#endif

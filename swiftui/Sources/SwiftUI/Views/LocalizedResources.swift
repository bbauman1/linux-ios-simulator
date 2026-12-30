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
extension Button where Label == Text { @_disfavoredOverload public init(_ title: LocalizedStringResource, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { Text(title) } } }
extension Button where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, systemImage: String, role: ButtonRole? = nil, action: @escaping @MainActor () -> Void) { self.init(role: role, action: action) { SwiftUI.Label(title, systemImage: systemImage) } }
}
extension Tab where Value == Never, Label == DefaultTabLabel {
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, systemImage: String, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
}
extension Tab where Label == DefaultTabLabel {
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringResource, systemImage: String, value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    @_disfavoredOverload nonisolated public init<T: Hashable>(_ title: LocalizedStringResource, systemImage: String, value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
}
extension View {
    @_disfavoredOverload nonisolated public func navigationTitle(_ title: LocalizedStringResource) -> some View { navigationTitle(Text(title)) }
    @_disfavoredOverload nonisolated public func navigationSubtitle(_ subtitle: LocalizedStringResource) -> some View { navigationSubtitle(Text(subtitle)) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, @ViewBuilder actions: @escaping () -> A, @ViewBuilder message: @escaping () -> M) -> some View { alert(Text(title), isPresented: isPresented, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func alert<A: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, @ViewBuilder actions: @escaping () -> A) -> some View { alert(Text(title), isPresented: isPresented, actions: actions) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func alert<A: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: @escaping (T) -> A) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping () -> A, @ViewBuilder message: @escaping () -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping () -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, T>(_ title: LocalizedStringResource, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: @escaping (T) -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions) }
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: LocalizedStringResource) -> some View { accessibilityLabel(Text(label)) }
}
#endif

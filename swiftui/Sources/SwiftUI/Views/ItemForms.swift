import Foundation

// Alerts and dialogs that show for as long as there is an item or an error. New in Xcode 27, for apps from iOS 15 on.

/// Reads the item in a body, so that the view updates when it changes.
private struct ItemReader<Item>: ViewModifier {
    @Binding var item: Item?
    let shown: @MainActor (Content, Binding<Bool>, Item?) -> AnyView
    init(item: Binding<Item?>, shown: @escaping @MainActor (Content, Binding<Bool>, Item?) -> AnyView) { (_item, self.shown) = (item, shown) }
    func body(content: Content) -> some View {
        let item = item
        shown(content, Binding(get: { self.item != nil }, set: { if !$0 { self.item = nil } }), item)
    }
}
extension View {
    nonisolated public func alert<A: View, T>(_ title: Text, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A) -> some View { modifier(ItemReader(item: data) { view, isPresented, item in AnyView(view.alert(title, isPresented: isPresented, presenting: item, actions: actions)) }) }
    nonisolated public func alert<A: View, M: View, T>(_ title: Text, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { modifier(ItemReader(item: data) { view, isPresented, item in AnyView(view.alert(title, isPresented: isPresented, presenting: item, actions: actions, message: message)) }) }
    nonisolated public func confirmationDialog<A: View, T>(_ title: Text, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A) -> some View { modifier(ItemReader(item: data) { view, isPresented, item in AnyView(view.confirmationDialog(title, isPresented: isPresented, titleVisibility: titleVisibility, presenting: item, actions: actions)) }) }
    nonisolated public func confirmationDialog<A: View, M: View, T>(_ title: Text, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { modifier(ItemReader(item: data) { view, isPresented, item in AnyView(view.confirmationDialog(title, isPresented: isPresented, titleVisibility: titleVisibility, presenting: item, actions: actions, message: message)) }) }
    nonisolated public func alert<A: View, T>(_ titleKey: LocalizedStringKey, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A) -> some View { alert(Text(titleKey), item: data, actions: actions) }
    nonisolated public func alert<A: View, M: View, T>(_ titleKey: LocalizedStringKey, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { alert(Text(titleKey), item: data, actions: actions, message: message) }
    nonisolated public func confirmationDialog<A: View, T>(_ titleKey: LocalizedStringKey, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A) -> some View { confirmationDialog(Text(titleKey), item: data, titleVisibility: titleVisibility, actions: actions) }
    nonisolated public func confirmationDialog<A: View, M: View, T>(_ titleKey: LocalizedStringKey, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { confirmationDialog(Text(titleKey), item: data, titleVisibility: titleVisibility, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func alert<A: View, T, S: StringProtocol>(_ title: S, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A) -> some View { alert(Text(title), item: data, actions: actions) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View, T, S: StringProtocol>(_ title: S, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { alert(Text(title), item: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, T, S: StringProtocol>(_ title: S, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A) -> some View { confirmationDialog(Text(title), item: data, titleVisibility: titleVisibility, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View, T, S: StringProtocol>(_ title: S, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { confirmationDialog(Text(title), item: data, titleVisibility: titleVisibility, actions: actions, message: message) }
    /// The error's description is the title.
    nonisolated public func alert<E: LocalizedError, A: View>(error: Binding<E?>, @ViewBuilder actions: @escaping () -> A) -> some View {
        modifier(ItemReader(item: error) { view, isPresented, item in AnyView(view.alert(isPresented: isPresented, error: item, actions: actions)) })
    }
    nonisolated public func alert<E: LocalizedError, A: View, M: View>(error: Binding<E?>, @ViewBuilder actions: @escaping (E) -> A, @ViewBuilder message: @escaping (E) -> M) -> some View {
        modifier(ItemReader(item: error) { view, isPresented, item in AnyView(view.alert(isPresented: isPresented, error: item, actions: actions, message: message)) })
    }
}
#if canImport(FoundationAdditions)
import FoundationAdditions

extension View {
    @_disfavoredOverload nonisolated public func alert<A: View, T>(_ title: LocalizedStringResource, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A) -> some View { alert(Text(title), item: data, actions: actions) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View, T>(_ title: LocalizedStringResource, item data: Binding<T?>, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { alert(Text(title), item: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, T>(_ title: LocalizedStringResource, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A) -> some View { confirmationDialog(Text(title), item: data, titleVisibility: titleVisibility, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View, T>(_ title: LocalizedStringResource, item data: Binding<T?>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping (T) -> A, @ViewBuilder message: @escaping (T) -> M) -> some View { confirmationDialog(Text(title), item: data, titleVisibility: titleVisibility, actions: actions, message: message) }
}
#endif

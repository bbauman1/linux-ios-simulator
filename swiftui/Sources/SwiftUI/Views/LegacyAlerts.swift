import Foundation

// The older ways to show alerts and choices, which describe them as values.

public struct Alert {
    public struct Button {
        let role: ButtonRole?, label: Text, action: (() -> Void)?
        public static func `default`(_ label: Text, action: (() -> Void)? = {}) -> Button { .init(role: nil, label: label, action: action) }
        public static func destructive(_ label: Text, action: (() -> Void)? = {}) -> Button { .init(role: .destructive, label: label, action: action) }
        public static func cancel(_ label: Text, action: (() -> Void)? = {}) -> Button { .init(role: .cancel, label: label, action: action) }
        public static func cancel(_ action: (() -> Void)? = {}) -> Button { .init(role: .cancel, label: Text("Cancel"), action: action) }
    }
    let title: Text, message: Text?, buttons: [Button]
    public init(title: Text, message: Text? = nil, dismissButton: Button? = nil) { (self.title, self.message, buttons) = (title, message, [dismissButton].compactMap { $0 }) }
    public init(title: Text, message: Text? = nil, primaryButton: Button, secondaryButton: Button) { (self.title, self.message, buttons) = (title, message, [primaryButton, secondaryButton]) }
}
public struct ActionSheet {
    public typealias Button = Alert.Button
    let title: Text, message: Text?, buttons: [Button]
    public init(title: Text, message: Text? = nil, buttons: [Button] = [.cancel()]) { (self.title, self.message, self.buttons) = (title, message, buttons) }
}
private struct LegacyButtons: View {
    let buttons: [Alert.Button]
    var body: some View {
        ForEach(Array(buttons.enumerated()), id: \.offset) { _, item in Button(role: item.role, action: { item.action?() }) { item.label } }
    }
}
extension View {
    nonisolated public func alert(isPresented: Binding<Bool>, content: @escaping () -> Alert) -> some View {
        presentation(isPresented, .alert) { let alert = content(); AlertBody(title: alert.title, message: alert.message, actions: LegacyButtons(buttons: alert.buttons), isDialog: false) }
    }
    nonisolated public func alert<Item: Identifiable>(item: Binding<Item?>, content: @escaping (Item) -> Alert) -> some View {
        presentation(item, .alert) { let alert = content($0); AlertBody(title: alert.title, message: alert.message, actions: LegacyButtons(buttons: alert.buttons), isDialog: false) }
    }
    nonisolated public func actionSheet(isPresented: Binding<Bool>, content: @escaping () -> ActionSheet) -> some View {
        modifier(DialogSource(isPresented: isPresented) { let sheet = content(); AlertBody(title: sheet.title, message: sheet.message, actions: LegacyButtons(buttons: sheet.buttons), isDialog: true, anchor: $0) })
    }
    nonisolated public func actionSheet<Item: Identifiable>(item: Binding<Item?>, content: @escaping (Item) -> ActionSheet) -> some View {
        modifier(DialogSource(isPresented: Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })) { anchor in
            if let shown = item.wrappedValue { let sheet = content(shown); AlertBody(title: sheet.title, message: sheet.message, actions: LegacyButtons(buttons: sheet.buttons), isDialog: true, anchor: anchor) }
        })
    }
}

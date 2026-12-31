import Foundation

/// Whether the rows of a list can be selected and deleted.
public enum EditMode: Hashable, Sendable {
    case inactive, transient, active
    public var isEditing: Bool { self != .inactive }
}
private struct EditModeKey: EnvironmentKey { static var defaultValue: Binding<EditMode>? { nil } }
extension EnvironmentValues { public var editMode: Binding<EditMode>? { get { self[EditModeKey.self] } set { self[EditModeKey.self] = newValue } } }

public struct EditButton: View {
    @Environment(\.editMode) private var mode
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isInBar) private var isInBar
    public init() {}
    public var body: some View {
        let isEditing = mode?.wrappedValue.isEditing == true
        let change: @MainActor () -> Void = { withAnimation { mode?.wrappedValue = isEditing ? .inactive : .active } }
        // As measured in bars of iOS 18.0 and 27.2.
        if isEditing, usesGlass, isInBar { Button("Done", systemImage: "checkmark", action: change).buttonStyle(.glassProminent) } else {
            let button = Button(action: change) { Text(isEditing ? "Done" : "Edit").lineLimit(1).fixedSize() }
            // It doesn't share its glass with the buttons beside it.
            if usesGlass, isInBar { button.buttonStyle(.glass) } else { button }
        }
    }
}

/// The rows a list has selected. A set of them needs edit mode, a single one does not.
struct ListSelection {
    let isMultiple: Bool, chosen: Set<AnyHashable>, toggle: @MainActor (AnyHashable) -> Void
    /// Selects a value of the list's kind, and says whether it was one. Then a way to select nothing.
    let pick: @MainActor (AnyHashable) -> Bool, clear: @MainActor () -> Void
    @MainActor init<Value: Hashable>(set: Binding<Set<Value>>) {
        isMultiple = true
        chosen = Set(set.wrappedValue.map { AnyHashable($0) })
        toggle = { tag in
            guard let value = tag.base as? Value else { return }
            if set.wrappedValue.contains(value) { set.wrappedValue.remove(value) } else { set.wrappedValue.insert(value) }
        }
        pick = { tag in if let value = tag.base as? Value { set.wrappedValue = [value]; return true } else { return false } }
        clear = { set.wrappedValue = [] }
    }
    @MainActor init<Value: Hashable>(single: Binding<Value?>) {
        isMultiple = false
        chosen = Set([single.wrappedValue].compactMap { $0.map { AnyHashable($0) } })
        toggle = { tag in if let value = tag.base as? Value { single.wrappedValue = value } }
        pick = { tag in if let value = tag.base as? Value { single.wrappedValue = value; return true } else { return false } }
        clear = { single.wrappedValue = nil }
    }
}

import Foundation

// Command and C, X or V outside of text fields: `copyable`, `cuttable` and `pasteDestination`.

#if canImport(CoreTransferable)
import CoreTransferable

/// Copied values of an app's own types. The clipboard itself has only text, so they count while its text is still the one that they came with.
@MainActor enum CopiedItems {
    private static var items: [Any] = [], text = ""
    static func write<T: Transferable>(_ new: [T]) {
        guard !new.isEmpty else { return }
        items = new
        text = new.map { $0 as? String ?? ($0 as? URL)?.absoluteString ?? ($0 as? AttributedString).map { String($0.characters) } ?? "\($0)" }.joined(separator: "\n")
        TextEditing.clipboard.write(text)
    }
    static func providers(for types: [UTType]) -> [NSItemProvider] {
        let now = TextEditing.clipboard.read(), found: [Any] = now == text && !items.isEmpty ? items : now.isEmpty ? [] : [now]
        return found.compactMap { $0 as? any Transferable }.flatMap { DragPayload.holding($0).providers.compactMap { $0 as? NSItemProvider } }.filter { item in types.contains { item.hasItemConformingToTypeIdentifier($0.identifier) } }
    }
    static func read<T: Transferable>(_ type: T.Type) -> [T] {
        let now = TextEditing.clipboard.read()
        if now == text, !items.isEmpty { return items.compactMap { $0 as? T } }
        if now.isEmpty { return [] }
        return (now as? T ?? (T.self == URL.self ? URL(string: now) as? T : nil) ?? (T.self == AttributedString.self ? AttributedString(now) as? T : nil)).map { [$0] } ?? []
    }
}
extension View {
    nonisolated private func editing(_ command: TextEditing.Command, _ run: @escaping @MainActor () -> Bool) -> some View {
        effect { $0.keyExtras = KeyExtras(); $0.keyExtras?.edit = (command, run) }
    }
    /// What Command-C copies, while no text field has the focus.
    nonisolated public func copyable<T: Transferable>(_ payload: @autoclosure @escaping () -> [T]) -> some View { editing(.copy) { let items = payload(); CopiedItems.write(items); return !items.isEmpty } }
    /// What Command-X takes out.
    nonisolated public func cuttable<T: Transferable>(for payloadType: T.Type = T.self, action: @escaping () -> [T]) -> some View { editing(.cut) { let items = action(); CopiedItems.write(items); return !items.isEmpty } }
    /// Gets what Command-V pastes, if the validator leaves something of it.
    nonisolated public func pasteDestination<T: Transferable>(for payloadType: T.Type = T.self, action: @escaping ([T]) -> Void, validator: @escaping ([T]) -> [T] = { $0 }) -> some View {
        editing(.paste) {
            let items = CopiedItems.read(T.self), valid = items.isEmpty ? [] : validator(items)
            if !valid.isEmpty { action(valid) }
            return !valid.isEmpty
        }
    }
}
#endif
extension ViewHost {
    /// The innermost view on top that has something to copy, or takes what is pasted.
    func editsItems(_ press: KeyPress, in tree: RenderNode) -> Bool {
        guard editing.input == nil, press.modifiers == .command, let command: TextEditing.Command = ["x": .cut, "c": .copy, "v": .paste][press.key.character] else { return false }
        func run(_ node: RenderNode) -> Bool {
            if node.children.reversed().contains(where: run) { return true }
            if let edit = node.keyExtras?.edit, edit.command == command { return edit.run() }
            return false
        }
        guard run(tree) else { return false }
        update()
        return true
    }
}

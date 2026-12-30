import Foundation

// Keys for views that aren't text fields: `focusable`, `focused` and `onKeyPress`.

struct KeyHandler { let phases: KeyPress.Phases, takes: (KeyPress) -> Bool, action: (KeyPress) -> KeyPress.Result }
private struct KeyHandlersKey: EnvironmentKey { static var defaultValue: [KeyHandler] { [] } }
extension EnvironmentValues {
    /// Those nearest to the focused view come last.
    var keyHandlers: [KeyHandler] { get { self[KeyHandlersKey.self] } set { self[KeyHandlersKey.self] = newValue } }
}
public struct FocusInteractions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let activate = Self(rawValue: 1), edit = Self(rawValue: 2), automatic = Self(rawValue: 4)
}
extension View {
    nonisolated private func onKey(_ phases: KeyPress.Phases, _ takes: @escaping (KeyPress) -> Bool, _ action: @escaping (KeyPress) -> KeyPress.Result) -> some View {
        transformEnvironment(\.keyHandlers) { $0.append(KeyHandler(phases: phases, takes: takes, action: action)) }
    }
    nonisolated public func onKeyPress(_ key: KeyEquivalent, action: @escaping () -> KeyPress.Result) -> some View { onKey([.down, .repeat], { $0.key == key }) { _ in action() } }
    nonisolated public func onKeyPress(_ key: KeyEquivalent, phases: KeyPress.Phases, action: @escaping (KeyPress) -> KeyPress.Result) -> some View { onKey(phases, { $0.key == key }, action) }
    nonisolated public func onKeyPress(keys: Set<KeyEquivalent>, phases: KeyPress.Phases = [.down, .repeat], action: @escaping (KeyPress) -> KeyPress.Result) -> some View { onKey(phases, { keys.contains($0.key) }, action) }
    nonisolated public func onKeyPress(characters: CharacterSet, phases: KeyPress.Phases = [.down, .repeat], action: @escaping (KeyPress) -> KeyPress.Result) -> some View {
        onKey(phases, { $0.characters.unicodeScalars.contains { characters.contains($0) } }, action)
    }
    nonisolated public func onKeyPress(phases: KeyPress.Phases = [.down, .repeat], action: @escaping (KeyPress) -> KeyPress.Result) -> some View { onKey(phases, { _ in true }, action) }

    nonisolated public func focusable(_ isFocusable: Bool = true) -> some View { KeyFocusView(content: self, isFocusable: isFocusable) }
    nonisolated public func focusable(_ isFocusable: Bool = true, interactions: FocusInteractions) -> some View { focusable(isFocusable) }
}

/// The view that keys go to when no text field has the focus.
@MainActor final class KeyFocus {
    let id: Int
    var handlers: [KeyHandler] = [], focusChanged: (Bool) -> Void = { _ in }
    init(id: Int) { self.id = id }
}
struct KeyFocusView<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, isFocusable: Bool
    func makeNode(_ context: NodeContext) -> Node { KeyFocusNode<Content>(context) }
}
final class KeyFocusNode<Content: View>: EvaluatingNode {
    private var child: Node?
    private lazy var focus = KeyFocus(id: id)
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        focus.handlers = env.keyHandlers
        focus.focusChanged = { [weak self] in if let binding = self?.env.focusBinding, binding.wrappedValue != $0 { binding.wrappedValue = $0 } }
        // The focus and the keys are for this view, not for a field inside it.
        let content = (view as! KeyFocusView<Content>).content
        child = reconcile(child, content.environment(\.focusBinding, nil), env)
        reevaluate()
    }
    override func reevaluate() {
        let wantsFocus = evaluate { env.focusBinding?.wrappedValue }, isFocusable = (view as! KeyFocusView<Content>).isFocusable
        host.scheduleAfterLayout { [weak self] in
            guard let self, isMounted, env.focusBinding?.wrappedValue == wantsFocus else { return }
            if wantsFocus == true, isFocusable { host.focusKeys(focus) } else if host.keyFocus === focus, wantsFocus != true || !isFocusable { host.focusKeys(nil) }
        }
    }
    override func makeItems() -> [LayoutItem] { child?.items ?? [] }
}
extension ViewHost {
    func focusKeys(_ new: KeyFocus?) {
        guard keyFocus !== new else { return }
        let old = keyFocus
        keyFocus = new
        old?.focusChanged(false)
        if new != nil { editing.focus(nil) }
        new?.focusChanged(true)
    }
    /// Offers a key to the focused view, and then to those around it.
    func press(_ character: Character, _ handlers: [KeyHandler]) -> Bool {
        let key = KeyEquivalent(character == "\n" ? "\r" : character)
        let press = KeyPress(key: key, characters: String(key.character), modifiers: character.isUppercase ? .shift : [], phase: .down)
        return handlers.reversed().contains { $0.phases.contains(.down) && $0.takes(press) && $0.action(press) == .handled }
    }
}

import Foundation

// Menu commands are for a menu bar, which a phone has not. Only their keyboard shortcuts work.

@MainActor @preconcurrency public protocol Commands {
    associatedtype Body: Commands
    @CommandsBuilder var body: Body { get }
}
extension Never: Commands {}
extension Optional: Commands where Wrapped: Commands { public var body: Never { fatalError() } }
extension Optional: CommandContent where Wrapped: Commands { var view: AnyView { map { commandView($0) } ?? AnyView(EmptyView()) } }
public struct EmptyCommands: Commands { nonisolated public init() {}; public var body: Never { fatalError() } }
@resultBuilder public struct CommandsBuilder {
    public static func buildExpression<C: Commands>(_ content: C) -> C { content }
    public static func buildBlock() -> EmptyCommands { EmptyCommands() }
    public static func buildIf<C: Commands>(_ content: C?) -> C? { content }
    @MainActor public static func buildLimitedAvailability<C: Commands>(_ content: C) -> _CommandList { _CommandList(views: [commandView(content)]) }
    public static func buildPartialBlock<C: Commands>(first: C) -> C { first }
    @MainActor public static func buildPartialBlock<A: Commands, B: Commands>(accumulated: A, next: B) -> _CommandList { _CommandList(views: [commandView(accumulated), commandView(next)]) }
    // The result has to name C, or an `if` without `else` has no way to tell it.
    public static func buildOptional<C: Commands>(_ content: C?) -> C? { content }
    @MainActor public static func buildEither<C: Commands>(first: C) -> _CommandList { _CommandList(views: [commandView(first)]) }
    @MainActor public static func buildEither<C: Commands>(second: C) -> _CommandList { _CommandList(views: [commandView(second)]) }
}
@MainActor protocol CommandContent { var view: AnyView { get } }
public struct _CommandList: Commands, CommandContent {
    let views: [AnyView]
    public var body: Never { fatalError() }
    var view: AnyView { AnyView(VStack { ForEach(Array(views.enumerated()), id: \.offset) { $0.element } }) }
}
/// Gives an app's own commands their environment and state.
private struct CommandsBox<C: Commands>: DynamicPropertyBox { var commands: C }
private struct CommandsView<C: Commands>: View {
    var box: CommandsBox<C>
    var body: some View { commandView(box.commands.body) }
}
@MainActor private func commandView<C: Commands>(_ commands: C) -> AnyView {
    if let known = commands as? any CommandContent { return known.view }
    return C.Body.self == Never.self ? AnyView(EmptyView()) : AnyView(CommandsView(box: CommandsBox(commands: commands)))
}
/// What a key press can reach without being drawn: closed menus, and the values of `focusedValue`.
final class KeyExtras {
    var menu: (@MainActor (ViewHost, FocusedValues) -> [RenderNode])?
    var value: ((inout FocusedValues) -> Void)?, isForScene = false
    /// What Command and X, C or V do here. It says whether there was anything to do.
    var edit: (command: TextEditing.Command, run: @MainActor () -> Bool)?
    init(menu: (@MainActor (ViewHost, FocusedValues) -> [RenderNode])? = nil) { self.menu = menu }
    /// The buttons of a menu that is closed.
    /// With `keptAs` they keep their state from one key press to the next, as an app's commands do.
    static func closed(_ content: some View, _ env: EnvironmentValues, keptAs id: Int? = nil) -> KeyExtras {
        nonisolated(unsafe) let content = content
        return KeyExtras { host, values in
            var env = env
            env.focusedValues = values
            return host.draw(VStack { content }, in: env, keptAs: id)
        }
    }
}
extension ViewHost {
    /// Values of the whole scene first, and over them those around the focused text field. Inner views win.
    func focusedValues(in tree: RenderNode) -> FocusedValues {
        var forScene: [(inout FocusedValues) -> Void] = [], forFocus: [(inout FocusedValues) -> Void] = []
        let focus = editing.input?.id
        /// Goes from the inside out, and says whether the focus is inside.
        func collect(_ node: RenderNode) -> Bool {
            var isFocused = focus != nil && node.interaction?.text?.id == focus
            for child in node.children where collect(child) { isFocused = true }
            if let extras = node.keyExtras, let value = extras.value {
                if extras.isForScene { forScene.append(value) } else if isFocused { forFocus.append(value) }
            }
            return isFocused
        }
        _ = collect(tree)
        var result = FocusedValues()
        for value in forScene.reversed() + forFocus.reversed() { value(&result) }
        return result
    }
}
private struct CommandsScene<Base: Scene>: Scene, WindowScene, DocumentScene {
    let base: Base, commands: AnyView
    var body: Never { fatalError() }
    var parts: [DocumentPart] { documentParts(of: base) }
    var rootView: AnyView {
        AnyView(windowView(of: base).modifyItems { [commands] base, id, env in EffectItem(base, id: id, env: env) { $0.keyExtras = KeyExtras.closed(commands, env, keptAs: id) } })
    }
}
public struct CommandGroupPlacement: Hashable, Sendable {
    let name: String
    public static let appInfo = Self(name: "appInfo"), appSettings = Self(name: "appSettings"), systemServices = Self(name: "systemServices"), appVisibility = Self(name: "appVisibility"), appTermination = Self(name: "appTermination")
    public static let newItem = Self(name: "newItem"), saveItem = Self(name: "saveItem"), importExport = Self(name: "importExport"), printItem = Self(name: "printItem"), undoRedo = Self(name: "undoRedo"), pasteboard = Self(name: "pasteboard")
    public static let textEditing = Self(name: "textEditing"), textFormatting = Self(name: "textFormatting"), toolbar = Self(name: "toolbar"), sidebar = Self(name: "sidebar"), windowSize = Self(name: "windowSize"), windowList = Self(name: "windowList")
    public static let singleWindowList = Self(name: "singleWindowList"), windowArrangement = Self(name: "windowArrangement"), help = Self(name: "help")
}
public struct CommandGroup<Content: View>: Commands, CommandContent {
    let content: Content
    var view: AnyView { AnyView(content) }
    public init(before group: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { content = addition() }
    public init(after group: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { content = addition() }
    public init(replacing group: CommandGroupPlacement, @ViewBuilder addition: () -> Content) { content = addition() }
    public var body: Never { fatalError() }
}
public struct CommandMenu<Content: View>: Commands, CommandContent {
    let content: Content
    var view: AnyView { AnyView(content) }
    public init(_ name: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.content = content() }
    public init(_ name: Text, @ViewBuilder content: () -> Content) { self.content = content() }
    @_disfavoredOverload public init<S: StringProtocol>(_ name: S, @ViewBuilder content: () -> Content) { self.content = content() }
    public var body: Never { fatalError() }
}
public struct SidebarCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct ToolbarCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct TextEditingCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct TextFormattingCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct InspectorCommands: Commands { public init() {}; public var body: Never { fatalError() } }
extension Scene {
    public func commands<C: Commands>(@CommandsBuilder content: () -> C) -> some Scene { CommandsScene(base: self, commands: commandView(content())) }
    public func commandsRemoved() -> some Scene { self }
    public func commandsReplaced<C: Commands>(@CommandsBuilder content: () -> C) -> some Scene { CommandsScene(base: self, commands: commandView(content())) }
}

// MARK: - Values of the focused view, which menu commands read

public protocol FocusedValueKey { associatedtype Value }
public struct FocusedValues {
    private var values: [ObjectIdentifier: Any] = [:]
    init() {}
    public subscript<Key: FocusedValueKey>(key: Key.Type) -> Key.Value? {
        get { values[ObjectIdentifier(key)] as? Key.Value }
        set { values[ObjectIdentifier(key)] = newValue }
    }
    /// An object by its type, for `focusedValue(object)`.
    subscript<T: AnyObject>(object type: T.Type) -> T? {
        get { values[ObjectIdentifier(type)] as? T }
        set { values[ObjectIdentifier(type)] = newValue }
    }
}
private struct FocusedValuesKey: EnvironmentKey { static var defaultValue: FocusedValues { .init() } }
extension EnvironmentValues { var focusedValues: FocusedValues { get { self[FocusedValuesKey.self] } set { self[FocusedValuesKey.self] = newValue } } }
/// Has a value only in menus and commands whose shortcut is pressed. In views on the screen it is nil.
@propertyWrapper public struct FocusedValue<Value>: DynamicProperty {
    private let keyPath: KeyPath<FocusedValues, Value?>
    @Environment(\.focusedValues) private var values
    nonisolated public init(_ keyPath: KeyPath<FocusedValues, Value?>) { self.keyPath = keyPath }
    nonisolated public init(_ objectType: Value.Type) where Value: AnyObject, Value: Observable { keyPath = \.[object: ObjectName<Value>()] }
    public var wrappedValue: Value? { values[keyPath: keyPath] }
}
/// Names a type in a key path, which needs something that can be compared.
struct ObjectName<T>: Hashable {}
extension FocusedValues { subscript<T: AnyObject>(object name: ObjectName<T>) -> T? { self[object: T.self] } }
@propertyWrapper public struct FocusedBinding<Value>: DynamicProperty {
    private let keyPath: KeyPath<FocusedValues, Binding<Value>?>
    @Environment(\.focusedValues) private var values
    nonisolated public init(_ keyPath: KeyPath<FocusedValues, Binding<Value>?>) { self.keyPath = keyPath }
    public var wrappedValue: Value? { get { values[keyPath: keyPath]?.wrappedValue } nonmutating set { if let newValue { values[keyPath: keyPath]?.wrappedValue = newValue } } }
    public var projectedValue: Binding<Value?> { let own = values[keyPath: keyPath]; return Binding(get: { own?.wrappedValue }, set: { if let new = $0 { own?.wrappedValue = new } }) }
}
extension View {
    nonisolated private func provides(isForScene: Bool, _ value: @escaping (inout FocusedValues) -> Void) -> some View {
        effect { $0.keyExtras = KeyExtras(); $0.keyExtras?.value = value; $0.keyExtras?.isForScene = isForScene }
    }
    nonisolated public func focusedValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value) -> some View { provides(isForScene: false) { $0[keyPath: keyPath] = value } }
    nonisolated public func focusedValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value?) -> some View { provides(isForScene: false) { if let value { $0[keyPath: keyPath] = value } } }
    nonisolated public func focusedValue<T: AnyObject & Observable>(_ object: T?) -> some View { provides(isForScene: false) { if let object { $0[object: T.self] = object } } }
    nonisolated public func focusedSceneValue<T: AnyObject & Observable>(_ object: T?) -> some View { provides(isForScene: true) { if let object { $0[object: T.self] = object } } }
    nonisolated public func focusedSceneValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value) -> some View { provides(isForScene: true) { $0[keyPath: keyPath] = value } }
    nonisolated public func focusedSceneValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value?) -> some View { provides(isForScene: true) { if let value { $0[keyPath: keyPath] = value } } }
}
// The same for observable objects of the older kind, which go by their type.
extension View {
    nonisolated public func focusedObject<T: ObservableObject>(_ object: T) -> some View { provides(isForScene: false) { $0[object: T.self] = object } }
    nonisolated public func focusedObject<T: ObservableObject>(_ object: T?) -> some View { provides(isForScene: false) { if let object { $0[object: T.self] = object } } }
    nonisolated public func focusedSceneObject<T: ObservableObject>(_ object: T) -> some View { provides(isForScene: true) { $0[object: T.self] = object } }
    nonisolated public func focusedSceneObject<T: ObservableObject>(_ object: T?) -> some View { provides(isForScene: true) { if let object { $0[object: T.self] = object } } }
}
@propertyWrapper public struct FocusedObject<ObjectType: ObservableObject>: DynamicProperty {
    @Environment(\.focusedValues) private var values
    nonisolated public init() {}
    public var wrappedValue: ObjectType? { values[object: ObjectType.self] }
    public var projectedValue: Wrapper? { wrappedValue.map { Wrapper(object: $0) } }
    @dynamicMemberLookup public struct Wrapper {
        let object: ObjectType
        public subscript<T>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, T>) -> Binding<T> { Binding(get: { object[keyPath: keyPath] }, set: { object[keyPath: keyPath] = $0 }) }
    }
}

import Foundation

// Menu commands are for a menu bar, which a phone has not. They compile and are never shown.

@MainActor @preconcurrency public protocol Commands {
    associatedtype Body: Commands
    @CommandsBuilder var body: Body { get }
}
extension Never: Commands {}
extension Optional: Commands where Wrapped: Commands { public var body: Never { fatalError() } }
public struct EmptyCommands: Commands { nonisolated public init() {}; public var body: Never { fatalError() } }
@resultBuilder public struct CommandsBuilder {
    public static func buildExpression<C: Commands>(_ content: C) -> C { content }
    public static func buildBlock() -> EmptyCommands { EmptyCommands() }
    public static func buildPartialBlock<C: Commands>(first: C) -> C { first }
    public static func buildPartialBlock<A: Commands, B: Commands>(accumulated: A, next: B) -> EmptyCommands { EmptyCommands() }
    /// Its `if` has no `else`; the content alone doesn't say which commands would be there without it.
    public static func buildIf<C: Commands>(_ content: C?) -> C? { content }
    public static func buildEither<C: Commands>(first: C) -> EmptyCommands { EmptyCommands() }
    public static func buildEither<C: Commands>(second: C) -> EmptyCommands { EmptyCommands() }
}
public struct CommandGroupPlacement: Hashable, Sendable {
    let name: String
    public static let appInfo = Self(name: "appInfo"), appSettings = Self(name: "appSettings"), systemServices = Self(name: "systemServices"), appVisibility = Self(name: "appVisibility"), appTermination = Self(name: "appTermination")
    public static let newItem = Self(name: "newItem"), saveItem = Self(name: "saveItem"), importExport = Self(name: "importExport"), printItem = Self(name: "printItem"), undoRedo = Self(name: "undoRedo"), pasteboard = Self(name: "pasteboard")
    public static let textEditing = Self(name: "textEditing"), textFormatting = Self(name: "textFormatting"), toolbar = Self(name: "toolbar"), sidebar = Self(name: "sidebar"), windowSize = Self(name: "windowSize"), windowList = Self(name: "windowList")
    public static let singleWindowList = Self(name: "singleWindowList"), windowArrangement = Self(name: "windowArrangement"), help = Self(name: "help")
}
public struct CommandGroup<Content: View>: Commands {
    public init(before group: CommandGroupPlacement, @ViewBuilder addition: () -> Content) {}
    public init(after group: CommandGroupPlacement, @ViewBuilder addition: () -> Content) {}
    public init(replacing group: CommandGroupPlacement, @ViewBuilder addition: () -> Content) {}
    public var body: Never { fatalError() }
}
public struct CommandMenu<Content: View>: Commands {
    public init(_ name: LocalizedStringKey, @ViewBuilder content: () -> Content) {}
    public init(_ name: Text, @ViewBuilder content: () -> Content) {}
    @_disfavoredOverload public init<S: StringProtocol>(_ name: S, @ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}
public struct SidebarCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct ToolbarCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct TextEditingCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct TextFormattingCommands: Commands { public init() {}; public var body: Never { fatalError() } }
public struct InspectorCommands: Commands { public init() {}; public var body: Never { fatalError() } }
extension Scene {
    public func commands<C: Commands>(@CommandsBuilder content: () -> C) -> some Scene { self }
    public func commandsRemoved() -> some Scene { self }
    public func commandsReplaced<C: Commands>(@CommandsBuilder content: () -> C) -> some Scene { self }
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
}
/// Always nil here, because only menu commands and other windows would read it.
@propertyWrapper public struct FocusedValue<Value> {
    nonisolated public init(_ keyPath: KeyPath<FocusedValues, Value?>) {}
    public var wrappedValue: Value? { nil }
}
@propertyWrapper public struct FocusedBinding<Value> {
    nonisolated public init(_ keyPath: KeyPath<FocusedValues, Binding<Value>?>) {}
    public var wrappedValue: Value? { get { nil } nonmutating set {} }
    public var projectedValue: Binding<Value?> { .constant(nil) }
}
extension View {
    nonisolated public func focusedValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value) -> some View { self }
    nonisolated public func focusedValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value?) -> some View { self }
    nonisolated public func focusedSceneValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value) -> some View { self }
    nonisolated public func focusedSceneValue<Value>(_ keyPath: WritableKeyPath<FocusedValues, Value?>, _ value: Value?) -> some View { self }
}

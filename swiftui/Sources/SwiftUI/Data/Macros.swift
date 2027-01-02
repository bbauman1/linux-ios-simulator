import Foundation

// The macros live in Sources/SwiftUIMacros. Code that uses them needs `-plugin-path` with the folder that holds
// libSwiftUIMacros.so; build-module.sh puts it in <output>/plugins.

/// Adds a value to the environment, a transaction, or another set of values that is extended with it.
@attached(accessor) @attached(peer, names: prefixed(__Key_))
public macro Entry() = #externalMacro(module: "SwiftUIMacros", type: "EntryMacro")

@freestanding(declaration)
public macro Preview(_ name: String? = nil, @ViewBuilder body: @escaping @MainActor () -> any View) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview(_ name: String? = nil, traits: PreviewTrait<Preview.ViewTraits>, _ additionalTraits: PreviewTrait<Preview.ViewTraits>..., @ViewBuilder body: @escaping @MainActor () -> any View) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
/// For one trait. Without it, Swift can't choose between this and UIKit's for a preview of more than one line.
@freestanding(declaration)
public macro Preview(_ name: String? = nil, traits: PreviewTrait<Preview.ViewTraits>, @ViewBuilder body: @escaping @MainActor () -> any View) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
/// One preview for each argument.
@freestanding(declaration)
public macro Preview<T>(_ name: String? = nil, traits: PreviewTrait<Preview.ViewTraits>..., arguments: [T], @ViewBuilder body: @escaping @MainActor (T) -> any View) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
/// Lets a preview have `@State` of its own.
@attached(peer) public macro Previewable() = #externalMacro(module: "SwiftUIMacros", type: "PreviewableMacro")

extension PreviewTrait where T == Preview.ViewTraits {
    public static func modifier<M: PreviewModifier>(_ modifier: M) -> Self { .defaultLayout }
}
/// The preview that a modifier changes.
public struct PreviewModifierContent: View {
    let content: AnyView
    public var body: some View { content }
}
@MainActor @preconcurrency public protocol PreviewModifier {
    associatedtype Context = Void
    associatedtype Body: View
    typealias Content = PreviewModifierContent
    static func makeSharedContext() async throws -> Context
    @ViewBuilder func body(content: Content, context: Context) -> Body
}
extension PreviewModifier where Context == Void { public static func makeSharedContext() async throws {} }

public protocol TransactionKey {
    associatedtype Value
    static var defaultValue: Value { get }
}
extension Transaction {
    struct Values: @unchecked Sendable { var stored: [ObjectIdentifier: Any] = [:] }
    public subscript<K: TransactionKey>(key: K.Type) -> K.Value {
        get { values.stored[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue }
        set { values.stored[ObjectIdentifier(key)] = newValue }
    }
}
public func withTransaction<R, V>(_ keyPath: WritableKeyPath<Transaction, V>, _ value: V, _ body: () throws -> R) rethrows -> R {
    var transaction = Transaction.current
    transaction[keyPath: keyPath] = value
    return try withTransaction(transaction, body)
}
/// Makes the default of an `@Entry`. In an app whose code is on the main actor by default, so is the value, though anyone may ask for it.
public func _entryDefault<T>(_ make: @MainActor () -> T) -> T { withoutActuallyEscaping(make) { unsafeBitCast($0, to: (() -> T).self)() } }

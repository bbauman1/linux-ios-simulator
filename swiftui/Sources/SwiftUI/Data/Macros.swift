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
/// Lets a preview have `@State` of its own.
@attached(peer) public macro Previewable() = #externalMacro(module: "SwiftUIMacros", type: "PreviewableMacro")

public struct Preview { public struct ViewTraits: Sendable {} }
public struct PreviewTrait<T>: Sendable {
    public static func fixedLayout(width: CGFloat, height: CGFloat) -> Self { .init() }
}
extension PreviewTrait where T == Preview.ViewTraits {
    public static var defaultLayout: Self { .init() }
    public static var sizeThatFitsLayout: Self { .init() }
    public static var portrait: Self { .init() }
    public static var portraitUpsideDown: Self { .init() }
    public static var landscapeLeft: Self { .init() }
    public static var landscapeRight: Self { .init() }
    public static func modifier<M: PreviewModifier>(_ modifier: M) -> Self { .init() }
}
public protocol PreviewModifier {
    associatedtype Context = Void
    associatedtype Body: View
    typealias Content = AnyView
    @MainActor @preconcurrency static func makeSharedContext() async throws -> Context
    @ViewBuilder @MainActor @preconcurrency func body(content: Content, context: Context) -> Body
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

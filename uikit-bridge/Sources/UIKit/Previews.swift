// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
/// Takes any statements with a view or a view controller at the end. Without it the compiler can't choose between this macro and SwiftUI's
/// for a body of several statements.
@resultBuilder public enum _PreviewBuilder {
    public static func buildExpression<T>(_ a: T) -> T { a }
    public static func buildPartialBlock<T>(first: T) -> T { first }
    public static func buildPartialBlock<T>(accumulated: some Any, next: T) -> T { next }
    public static func buildFinalResult<T: UIResponder>(_ a: T) -> UIResponder { a }
}
@freestanding(declaration)
public macro Preview(_ name: String? = nil, @_PreviewBuilder body: @escaping @MainActor () -> UIResponder) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")

// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
// One macro for views and view controllers: with two, the compiler can't choose for a body of several statements.
@freestanding(declaration)
public macro Preview(_ name: String? = nil, body: @escaping @MainActor () -> UIResponder) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")

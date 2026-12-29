// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
@freestanding(declaration)
public macro Preview(_ name: String? = nil, body: @escaping @MainActor () -> UIViewController) = #externalMacro(module: "PreviewMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview(_ name: String? = nil, body: @escaping @MainActor () -> UIView) = #externalMacro(module: "PreviewMacros", type: "PreviewMacro")

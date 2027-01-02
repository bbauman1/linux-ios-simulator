#if canImport(DeveloperToolsSupport)
@_exported import DeveloperToolsSupport

// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest, and its simpler forms win where both fit.
@freestanding(declaration)
public macro Preview(_ name: String? = nil, traits: PreviewTrait<Preview.ViewTraits>..., body: @escaping @MainActor () -> UIViewController) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview(_ name: String? = nil, traits: PreviewTrait<Preview.ViewTraits>..., body: @escaping @MainActor () -> UIView) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
#endif

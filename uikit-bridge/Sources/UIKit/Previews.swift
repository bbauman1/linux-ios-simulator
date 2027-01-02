#if canImport(DeveloperToolsSupport)
@_exported import DeveloperToolsSupport

// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
// One macro for views and view controllers, with a parameter that nobody passes: then Swift takes SwiftUI's wherever both fit,
// as for a preview of a SwiftUI view that has more than one line.
@freestanding(declaration)
public macro Preview<P: UIResponder>(_ name: String? = nil, traits: PreviewTrait<Preview.ViewTraits>..., body: @escaping @MainActor () -> P, _unused: Void = ()) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
#endif

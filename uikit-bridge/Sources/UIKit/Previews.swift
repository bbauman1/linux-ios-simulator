// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
// One macro for views and view controllers, with a parameter that nobody passes: then Swift takes SwiftUI's wherever both fit,
// as for a preview of a SwiftUI view that has more than one line.
@freestanding(declaration)
public macro Preview<P: UIResponder>(_ name: String? = nil, body: @escaping @MainActor () -> P, _unused: Void = ()) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview<P: UIResponder>(_ name: String? = nil, traits: _PreviewTrait, _ additionalTraits: _PreviewTrait..., body: @escaping @MainActor () -> P, _unused: Void = ()) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
/// How big or how turned the canvas shows a preview, for files that import only UIKit.
public struct _PreviewTrait: Sendable {
    public static func fixedLayout(width: Double, height: Double) -> Self { .init() }
    public static var defaultLayout: Self { .init() }
    public static var sizeThatFitsLayout: Self { .init() }
    public static var portrait: Self { .init() }
    public static var portraitUpsideDown: Self { .init() }
    public static var landscapeLeft: Self { .init() }
    public static var landscapeRight: Self { .init() }
}

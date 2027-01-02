// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
@freestanding(declaration)
public macro Preview(_ name: String? = nil, body: @escaping @MainActor () -> UIViewController) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview(_ name: String? = nil, body: @escaping @MainActor () -> UIView) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview(_ name: String? = nil, traits: _PreviewTrait, _ additionalTraits: _PreviewTrait..., body: @escaping @MainActor () -> UIViewController) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview(_ name: String? = nil, traits: _PreviewTrait, _ additionalTraits: _PreviewTrait..., body: @escaping @MainActor () -> UIView) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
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
